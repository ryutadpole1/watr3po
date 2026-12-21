# watr3po project memory

- Repo is `ryutadpole1/watr3po`; Cydia source `https://ryutadpole1.github.io/watr3po/`; source label `watr3po`.
- Package IDs stay `com.wat3ruse.*` for update continuity.
- FutiOS is an iOS 6 ESPN client; watcord3r is the iOS 6 screen recorder.
- See `.openhands/memory/2026-12-21.md` for release history and build details.
- Linux FutiOS build: Theos toolchain clang 11 + cctools ld64-609; use `TARGET=iphone:clang:6.1:6.0` and the iOS 6.1 SDK. Do not use the 9.3 SDK/default linker: that build crashes on launch on iOS 6. `ld64.lld` cannot link armv7.
- Release flow: build deb in `futios/packages`, copy to `debs/`, regenerate `Packages` with `dpkg-scanpackages -m debs /dev/null`, gzip/bzip2, update `Release`, push main.
- FutiOS 1.5.6 is the current profile build: followed team entries store the league slug (`eng.1`, `fifa.world`), which is also the ESPN league path for team/news/roster/stats/standings. ESPN lacks transfers/trophies, so `FTWiki` parses Wikipedia season/club pages.
