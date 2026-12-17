<p align="center"><img src="Media/icon-1024.png" width="128" alt="KeepStatus"></p>

# KeepStatus

<p align="center">
  <a href="https://mellamocarl.github.io/repo/add/sileo/"><img src="https://img.shields.io/badge/Add_to-Sileo-2F80ED?style=for-the-badge" alt="Add to Sileo"></a>
  <a href="https://mellamocarl.github.io/repo/add/zebra/"><img src="https://img.shields.io/badge/Add_to-Zebra-8E44AD?style=for-the-badge" alt="Add to Zebra"></a>
  <a href="https://mellamocarl.github.io/repo/add/cydia/"><img src="https://img.shields.io/badge/Add_to-Cydia-A0522D?style=for-the-badge" alt="Add to Cydia"></a>
</p>

Keeps the full iPadOS status bar visible in Split View when one of the two apps goes fullscreen, for example while watching a video.

<p align="center">
  <img src="Media/demo.gif" width="640" alt="KeepStatus moving the hidden status bar items to the other Split View app">
</p>

## Features

- **Full status bar in Split View**: when one app hides its status bar, you normally lose either the time and date or the Wi‑Fi and battery. KeepStatus moves the hidden side's items onto the other app's status bar, around its multitasking dots, and puts them back when fullscreen ends.
- **Smooth**: items fade in and out like the stock status bar.
- **Every Split View layout**: 50/50, 70/30 and 30/70, in landscape and portrait.
- **Nothing to set up**: no settings, it works as soon as it's installed.
- **Lightweight**: it moves SpringBoard's own status bar regions instead of drawing a copy.

## Installation

Add my repo to Sileo, Zebra or Cydia on your iPad and install **KeepStatus**:

```
https://mellamocarl.github.io/repo/
```

You can also download the `.deb` from [Releases](https://github.com/MeLlamoCarl/KeepStatus/releases): `iphoneos-arm64` for rootless, `iphoneos-arm` for rootful.

## Requirements

- iPad on iPadOS 15 or later (it does nothing on iPhone).
- Rootless or rootful jailbreak. Tested on an iPad with iPadOS 18.6 and Dopamine (rootless); the rootful build has not been tested on a device.

## Building

Requires [Theos](https://theos.dev).

```bash
make package FINALPACKAGE=1            # rootless (iphoneos-arm64)
make package FINALPACKAGE=1 ROOTFUL=1  # rootful (iphoneos-arm)
```

## Contact

- X: [@mellamocarl69](https://x.com/mellamocarl69)
- GitHub: [MeLlamoCarl](https://github.com/MeLlamoCarl)

## License

[MIT](LICENSE). © MeLlamoCarl.
