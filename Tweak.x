#import <UIKit/UIKit.h>
#import <objc/runtime.h>

@interface STUIStatusBar : UIView
@property (nonatomic, copy) NSArray<NSString *> *enabledPartIdentifiers;
@property (nonatomic, readonly) NSDictionary *regions;
@end

@interface STUIStatusBar_Wrapper : UIView
@property (nonatomic, readonly) STUIStatusBar *statusBar;
@property (nonatomic, copy) NSArray<NSString *> *enabledPartIdentifiers;
@end

static NSHashTable<STUIStatusBar_Wrapper *> *ks_wrappers(void) {
    static NSHashTable *table = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        table = [NSHashTable weakObjectsHashTable];
    });
    return table;
}

static const void *kKSOriginalPartsKey = &kKSOriginalPartsKey;
static const void *kKSBorrowedPartKey = &kKSBorrowedPartKey;
static BOOL sApplyingOverride = NO;
static BOOL sReconcileScheduled = NO;

static NSArray<NSString *> *ks_getOriginalParts(STUIStatusBar *sb) {
    return objc_getAssociatedObject(sb, kKSOriginalPartsKey);
}

static void ks_setOriginalParts(STUIStatusBar *sb, NSArray<NSString *> *parts) {
    objc_setAssociatedObject(sb, kKSOriginalPartsKey, parts, OBJC_ASSOCIATION_COPY_NONATOMIC);
}

static NSString *ks_getBorrowedPart(STUIStatusBar *sb) {
    return objc_getAssociatedObject(sb, kKSBorrowedPartKey);
}

static void ks_setBorrowedPart(STUIStatusBar *sb, NSString *part) {
    objc_setAssociatedObject(sb, kKSBorrowedPartKey, part, OBJC_ASSOCIATION_COPY_NONATOMIC);
}

static STUIStatusBar *ks_statusBarFromWrapper(UIView *wrapper) {
    if ([wrapper respondsToSelector:@selector(statusBar)]) {
        id sb = [wrapper performSelector:@selector(statusBar)];
        if (sb && [NSStringFromClass([sb class]) isEqualToString:@"STUIStatusBar"]) {
            return sb;
        }
    }
    for (UIView *sub in wrapper.subviews) {
        if ([NSStringFromClass([sub class]) isEqualToString:@"STUIStatusBar"]) {
            return (STUIStatusBar *)sub;
        }
    }
    return nil;
}

static UIView *ks_snapshotContainerForView(UIView *view) {
    UIView *cur = view.superview;
    while (cur) {
        if ([NSStringFromClass([cur class]) isEqualToString:@"SBReusableSnapshotItemContainer"]) {
            return cur;
        }
        cur = cur.superview;
    }
    return nil;
}

static BOOL ks_isWrapperHidden(UIView *wrapper) {
    return wrapper.hidden || wrapper.alpha < 0.05;
}

static NSString *ks_regionKeyForPart(NSString *part) {
    if ([part isEqualToString:@"leadingPartIdentifier"]) return @"leading";
    if ([part isEqualToString:@"trailingPartIdentifier"]) return @"trailing";
    return nil;
}

static void ks_applyBorrowedPart(STUIStatusBar_Wrapper *wrapper, STUIStatusBar *sb, NSString *newBorrowedPart) {
    NSString *currentBorrowed = ks_getBorrowedPart(sb);
    if ((currentBorrowed == nil && newBorrowedPart == nil) || [currentBorrowed isEqualToString:newBorrowedPart]) {
        return;
    }

    NSArray<NSString *> *origParts = ks_getOriginalParts(sb);
    if (!origParts) return;

    ks_setBorrowedPart(sb, newBorrowedPart);

    if (newBorrowedPart) {
        NSMutableArray *combined = [origParts mutableCopy];
        if (![combined containsObject:newBorrowedPart]) {
            [combined addObject:newBorrowedPart];
        }
        NSString *regionKey = ks_regionKeyForPart(newBorrowedPart);
        id region = regionKey ? sb.regions[regionKey] : nil;
        UIView *contentView = region ? [region valueForKey:@"contentView"] : nil;

        [UIView performWithoutAnimation:^{
            sApplyingOverride = YES;
            if ([wrapper respondsToSelector:@selector(setEnabledPartIdentifiers:)]) {
                wrapper.enabledPartIdentifiers = combined;
            } else {
                sb.enabledPartIdentifiers = combined;
            }
            sApplyingOverride = NO;
            [wrapper layoutIfNeeded];
            [sb layoutIfNeeded];
            UIView *cv = region ? [region valueForKey:@"contentView"] : contentView;
            if (cv) {
                cv.alpha = 0.0;
            }
        }];

        dispatch_async(dispatch_get_main_queue(), ^{
            if (![ks_getBorrowedPart(sb) isEqualToString:newBorrowedPart]) return;
            UIView *cv = region ? [region valueForKey:@"contentView"] : contentView;
            if (cv) {
                cv.alpha = 0.0;
                [UIView animateWithDuration:0.3
                                      delay:0.0
                                    options:UIViewAnimationOptionCurveEaseInOut | UIViewAnimationOptionBeginFromCurrentState
                                 animations:^{
                    cv.alpha = 1.0;
                } completion:nil];
            }
        });
    } else {
        NSString *regionKey = ks_regionKeyForPart(currentBorrowed);
        id region = regionKey ? sb.regions[regionKey] : nil;
        UIView *contentView = region ? [region valueForKey:@"contentView"] : nil;
        if (contentView) {
            [UIView animateWithDuration:0.25
                                  delay:0.0
                                options:UIViewAnimationOptionCurveEaseInOut | UIViewAnimationOptionBeginFromCurrentState
                             animations:^{
                contentView.alpha = 0.0;
            } completion:^(BOOL finished) {
                if (ks_getBorrowedPart(sb) != nil) {
                    contentView.alpha = 1.0;
                    return;
                }
                NSArray<NSString *> *latestOrig = ks_getOriginalParts(sb);
                sApplyingOverride = YES;
                if ([wrapper respondsToSelector:@selector(setEnabledPartIdentifiers:)]) {
                    wrapper.enabledPartIdentifiers = latestOrig;
                } else {
                    sb.enabledPartIdentifiers = latestOrig;
                }
                sApplyingOverride = NO;
                contentView.alpha = 1.0;
            }];
        } else {
            sApplyingOverride = YES;
            if ([wrapper respondsToSelector:@selector(setEnabledPartIdentifiers:)]) {
                wrapper.enabledPartIdentifiers = origParts;
            } else {
                sb.enabledPartIdentifiers = origParts;
            }
            sApplyingOverride = NO;
        }
    }
}

static void ks_reconcile(void) {
    sReconcileScheduled = NO;

    STUIStatusBar_Wrapper *leftWrapper = nil;
    STUIStatusBar *leftSB = nil;
    STUIStatusBar_Wrapper *rightWrapper = nil;
    STUIStatusBar *rightSB = nil;

    for (STUIStatusBar_Wrapper *w in [ks_wrappers() allObjects]) {
        if (!w.window) continue;
        if (![NSStringFromClass([w.window class]) isEqualToString:@"SBMainSwitcherWindow"]) continue;
        UIView *container = ks_snapshotContainerForView(w);
        if (!container || container.hidden || container.alpha < 0.5) continue;

        STUIStatusBar *sb = ks_statusBarFromWrapper(w);
        if (!sb) continue;

        NSArray<NSString *> *orig = ks_getOriginalParts(sb);
        if (!orig) {
            orig = sb.enabledPartIdentifiers;
            if (orig) ks_setOriginalParts(sb, orig);
        }
        if (!orig) continue;

        BOOL hasLeading = [orig containsObject:@"leadingPartIdentifier"];
        BOOL hasTrailing = [orig containsObject:@"trailingPartIdentifier"];
        if (hasLeading && !hasTrailing) {
            leftWrapper = w;
            leftSB = sb;
        } else if (hasTrailing && !hasLeading) {
            rightWrapper = w;
            rightSB = sb;
        }
    }

    if (leftWrapper && rightWrapper) {
        BOOL leftHidden = ks_isWrapperHidden(leftWrapper);
        BOOL rightHidden = ks_isWrapperHidden(rightWrapper);

        if (leftHidden && !rightHidden) {
            ks_applyBorrowedPart(leftWrapper, leftSB, nil);
            ks_applyBorrowedPart(rightWrapper, rightSB, @"leadingPartIdentifier");
        } else if (rightHidden && !leftHidden) {
            ks_applyBorrowedPart(rightWrapper, rightSB, nil);
            ks_applyBorrowedPart(leftWrapper, leftSB, @"trailingPartIdentifier");
        } else {
            ks_applyBorrowedPart(leftWrapper, leftSB, nil);
            ks_applyBorrowedPart(rightWrapper, rightSB, nil);
        }
    } else {
        for (STUIStatusBar_Wrapper *w in [ks_wrappers() allObjects]) {
            STUIStatusBar *sb = ks_statusBarFromWrapper(w);
            if (sb && ks_getBorrowedPart(sb)) {
                ks_applyBorrowedPart(w, sb, nil);
            }
        }
    }
}

static void ks_scheduleReconcile(void) {
    if (sReconcileScheduled) return;
    sReconcileScheduled = YES;
    dispatch_async(dispatch_get_main_queue(), ^{
        ks_reconcile();
    });
}

%hook STUIStatusBar_Wrapper

- (void)didMoveToWindow {
    %orig;
    if (self.window && [NSStringFromClass([self.window class]) isEqualToString:@"SBMainSwitcherWindow"]) {
        [ks_wrappers() addObject:self];
        ks_scheduleReconcile();
    }
}

- (void)setHidden:(BOOL)hidden {
    BOOL changed = (self.hidden != hidden);
    %orig;
    if (changed && self.window && [NSStringFromClass([self.window class]) isEqualToString:@"SBMainSwitcherWindow"]) {
        [ks_wrappers() addObject:self];
        ks_scheduleReconcile();
    }
}

- (void)setAlpha:(CGFloat)alpha {
    BOOL wasHidden = ks_isWrapperHidden(self);
    %orig;
    BOOL nowHidden = ks_isWrapperHidden(self);
    if (wasHidden != nowHidden && self.window && [NSStringFromClass([self.window class]) isEqualToString:@"SBMainSwitcherWindow"]) {
        [ks_wrappers() addObject:self];
        ks_scheduleReconcile();
    }
}

%end

%hook STUIStatusBar

- (void)setEnabledPartIdentifiers:(NSArray<NSString *> *)parts {
    if (!sApplyingOverride) {
        ks_setOriginalParts(self, parts);
        NSString *borrowed = ks_getBorrowedPart(self);
        if (borrowed && parts && ![parts containsObject:borrowed]) {
            NSMutableArray *combined = [parts mutableCopy];
            [combined addObject:borrowed];
            %orig(combined);
            ks_scheduleReconcile();
            return;
        }
        %orig;
        ks_scheduleReconcile();
        return;
    }
    %orig;
}

%end
