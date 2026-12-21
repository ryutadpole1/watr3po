# watr3po project memory

- Repo is `ryutadpole1/watr3po`; Cydia source `https://ryutadpole1.github.io/watr3po/`; source label `watr3po`.
- Package IDs stay `com.wat3ruse.*` for update continuity.
- FutiOS is an iOS 6 ESPN client; watcord3r is the iOS 6 screen recorder; `com.wat3ruse.pinteresti6fix` is the iOS 6 Pinterest network fix, displayed as `watint3rest`.
- See `.openhands/memory/2026-12-21.md` for release history and build details.
- Linux FutiOS build: Theos toolchain clang 11 + cctools ld64-609; use `TARGET=iphone:clang:6.1:6.0` and the iOS 6.1 SDK. Do not use the 9.3 SDK/default linker: that build crashes on launch on iOS 6. `ld64.lld` cannot link armv7.
- Release flow: build deb in `futios/packages`, copy to `debs/`, regenerate `Packages` with `dpkg-scanpackages -m debs /dev/null`, gzip/bzip2, update `Release`, push main.
- FutiOS 1.5.8 is current: followed team entries store the league slug (`eng.1`, `fifa.world`), which is also the ESPN league path for team/news/roster/stats/standings. Transfers use ESPN `site.api.espn.com/apis/site/v2/sports/soccer/{league}/transactions?team={id}&season={year}` (try current season, then two previous). Trophies use SofaScore `www.sofascore.com/api/v1/team/{id}/achievements` (confirmed endpoint; `/trophies` is not the real one) after resolving the team via `search/all?q=`.
- SofaScore API is blocked with 403 from the Linux build host, but the iOS app already reaches SofaScore for lineups. ESPN transactions for Arsenal were empty for 2026 and populated for 2025/2024, so the app falls back by season.
- Pinterest fix: `pinterestfix/` targets bundle `pinterest` with `TARGET=iphone:clang:6.1:6.0`; package `com.wat3ruse.pinteresti6fix`, display name `watint3rest`, current 1.0.2. It rewrites Pinterest/pinimg web URLs to HTTPS and sets Safari UA/Referer/Accept-Language/app-state headers, but explicitly leaves `api.pinterest.com` untouched so the app's OAuth signature survives login/signup. Forces cookie policy Always. Build with `pinterestfix/build_linux.sh`.
- Pinterest 3.8.1 API: login is `POST https://api.pinterest.com/v3/login/` with `username_or_email`, `password`, `first_login`; signup `register/email/`. `CBLPinterestClient requestWithMethod:` appends `client_id=1431599`, `timestamp`, `oauth_signature`. If 1.0.2 still fails, old client credentials are likely rejected server-side.
- Theos environment is at `/home/openhands/theos` with clang 11 and iOS 6.1 SDK from `itsMaz1n/ios-sdk`; `dpkg-scanpackages` must use `-m` to keep all package versions.
- Git history was rewritten on 2026-12-21 to purge the old tweak; older commit hashes in the daily log are obsolete.
