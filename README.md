# KeepStatus

<p align="center">
  <img src="Media/icon-1024.png" width="128" alt="KeepStatus icon">
</p>

Keeps the full **iPadOS status bar** visible in **Split View** when one of the two apps enters fullscreen (such as watching a video).

Normally, when the left or right Split View app hides its status bar, you lose either the time & date or the Wi-Fi & battery indicators. **KeepStatus** smoothly relocates the hidden side's status bar elements onto the other app's status bar, aligned around its multitasking dots, and restores them when fullscreen ends.

<p align="center">
  <img src="Media/demo.gif" alt="KeepStatus demo">
</p>

## Features

- **Zero configuration:** works automatically out of the box.
- **Smooth transitions:** native fade-in and fade-out animations.
- **All Split View layouts:** supports 50/50, 70/30, 30/70, landscape, and portrait.
- **Lightweight & native:** hooks SpringBoard's `STUIStatusBar` regions directly without duplicating views.

## Compatibility

- **Device:** iPad (Split View)
- **OS:** iPadOS 15.0+ (tested on iPadOS 18.6, Dopamine rootless)
- **Architecture:** Rootless (`iphoneos-arm64`) and Rootful (`iphoneos-arm`)

## Building

Requires [Theos](https://theos.dev).

```bash
# Rootless (default)
make package FINALPACKAGE=1

# Rootful
make package FINALPACKAGE=1 ROOTFUL=1
```
