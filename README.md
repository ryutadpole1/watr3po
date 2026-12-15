# wat3ruse — Cydia Repo & Pinterest iOS 6 Fix Tweak

Repo URL: `https://ryutadpole1.github.io/wat3ruse/`

## Structure

- `tweak/` — Theos tweak source (`Tweak.x`, `Makefile`, `control`, `wat3ruse.plist`)
- `debs/` — `.deb` packages go here (Cydia installs from this directory)
- `Packages` / `Packages.bz2` — Cydia index generated with `dpkg-scanpackages`
- `Release` — signed/unsigned release metadata

## How to add the repo in Cydia/Sileo

1. Sources → Edit → Add → `https://ryutadpole1.github.io/wat3ruse/`
2. Install **wat3ruse - Pinterest iOS 6 Fix**

## Building the tweak

Requires macOS + Xcode + Theos (or theos on Linux):

```
cd tweak
make package
```

## ⚠️ Token safety


GitHub token was used for initial setup. It has been removed from this repo.
