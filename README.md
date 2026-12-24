# watr3po

Repo URL: `https://ryutadpole1.github.io/watr3po/`

## Packages

- **watcord3r** (`com.wat3ruse.screenrecorder`) — iOS 6+ screen recorder for armv7/armv7s (iPhone 4/4S/5, iPad 2/3/4, iPod touch 5). Includes the **watcord3r** app.
- **watint3rest** (`com.wat3ruse.pinteresti6fix`) — MobileSubstrate tweak for Pinterest 3.8.1 on iOS 6. 1.0.8 skips the `CBLActiveUser` notification/contact calls whose completion blocks crash after login; it does not modify requests.
- **wat3rbook** (`com.wat3ruse.wat3rbook`) — Facebook compatibility fix for iOS 6: version spoof, update-alert suppression, User-Agent rewrite and optional session-cookie import.
- **wat3rbook-MSG** (`com.wat3ruse.wat3rbookmsg`) — Messenger compatibility fix for iOS 6 with the same features and Messenger-specific version spoof.
- **wat3rsound** (`com.wat3ruse.wat3rsound`, beta) — MobileSubstrate tweak for the official SoundCloud 2.7.2 app on iOS 6. 0.2.10 keeps the check screen tappable and identifies DataDome Device check pages, then rewrites retired v1 API calls to v2 and restores stream URLs.
- **SoundCloud 2.7.2 (wat3rsound)** (`com.wat3ruse.soundcloud272`) — Cydia app package that installs the decrypted SoundCloud 2.7.2 app and depends on `com.wat3ruse.wat3rsound`.
- **FutiOS** (`com.wat3ruse.futios`) — ESPN and SofaScore football scores, league tables, full club and nation profiles, FotMob-style lineups, player profiles, transfers, trophies, goal events, news, TV listings and club following for **iOS 6.0+**. **iOS 5 support is deprecated and removed.**

## FutiOS for Android (beta)

The first Android port lives in [`futios-android/`](futios-android/). It targets API 37 (Android 17) with a minimum of API 24 (Android 7.0).

Installable APK: [`futios-android/out/FutiOS-0.1.0-android-debug.apk`](futios-android/out/FutiOS-0.1.0-android-debug.apk)

This build covers the core iOS app flow: date scoreboards, league tables, match events/stats/lineups, club and nation following, and the info screen. Team profiles, player profiles, news and TV tabs are the next phase. Build instructions are in [`futios-android/README.md`](futios-android/README.md). This is an Android APK, not a Cydia/Debian package, so it does not appear in `Packages`.

## wat3rbook / wat3rbook-MSG 0.1.0 beta

Two separate compatibility packages:

- `com.wat3ruse.wat3rbook` — **wat3rbook** for `com.facebook.Facebook`. Reports `FBAppVersion` `544.0.0.57.70`, `FBPlatformVersion` `544.0.0` and bundle version `544.0.0` inside the process, without editing the signed app.
- `com.wat3ruse.wat3rbookmsg` — **wat3rbook-MSG** for `com.facebook.Messenger`. Reports `FBAppVersion` `447.0.0.43.106` and `FBPlatformVersion` `447.0.0` inside the process.

Both packages also:

- rewrite the `FBAV/...` token in the outgoing User-Agent;
- suppress forced-update alerts containing “update required”, “new version”, “no longer supported”, “please update” or “upgrade required”;
- optionally import Facebook web-session cookies at launch.

Cookie file paths:

```text
/var/mobile/Documents/wat3rbook.json      (Facebook)
/var/mobile/Documents/wat3rbook-msg.json  (Messenger; messenger.json also accepted)
```

Format:

```json
{
    "cookies": {
        "c_user": "...",
        "xs": "...",
        "datr": "...",
        "sb": "...",
        "fr": "..."
    }
}
```

`c_user` and `xs` are the important cookies. They must come from a logged-in Facebook web session. Install the tweak, respring, then launch the app.

These spoofs get past the client-side version walls. Facebook still enforces server-side minimum client versions, and Messenger has moved some messaging to end-to-end encryption. The tweaks cannot restore a protocol the server no longer accepts, and they do not fully fix Facebook's system-account integration.

## wat3rsound 0.2.10 beta
- The check screen now clears every `UIApplication` interaction-ignore count and re-enables the window/view hierarchy, so Cancel and Reload keep working.
- A DataDome **Device check** page is now labelled correctly: it is a passive JavaScript check, not an audio puzzle. It has nothing to press.
## wat3rsound 0.2.9 beta
- DataDome was returning a **Device check** page with no audio when the challenge was fetched with the iOS 6 User-Agent. 0.2.9 fetches the challenge with a modern iOS Safari User-Agent, decodes HTML entities, and saves the page to `/var/mobile/Library/Preferences/wat3rsound-check.html` if parsing fails.
## wat3rsound 0.2.8 beta

- Play audio was silent because the remote WAV was handed straight to `AVPlayer`. 0.2.8 downloads the WAV with the challenge page's headers and cookies, then plays the downloaded data with `AVAudioPlayer`.
- The status line now reports the HTTP status/size if the audio download fails, or the audio-format error if iOS cannot decode it.

## wat3rsound 0.2.7 beta

- 0.2.6 removed the `client_id` query from the sign-in URL. SoundCloud needs that query, so 0.2.6 returned HTTP 401 for valid credentials. 0.2.7 restores it.
- The native check now requests identity encoding, accepts single- or double-quoted values, falls back to any `.wav` URL and the challenge URL query parameters, and shows the response title/size when it still cannot parse the page.
- The check controller also clears `isIgnoringInteractionEvents`, which restores taps if the SoundCloud login screen left them disabled.

## wat3rsound 0.2.6 beta

- Root cause of the loop: adding `?client_id=...` plus browser `Origin`/`Referer`/CSRF headers to the sign-in POST makes `api-auth.soundcloud.com/sign-in` return DataDome's challenge JSON. That is why the check page kept appearing and why it had no usable audio challenge.
- 0.2.6 posts to `/sign-in` without the query string and without `Origin`, `Referer`, `X-Csrf-Token`, `X-Anonymous-Id` or `X-Tracking-Anonymous-Id`. The same request returns a normal `401` for wrong credentials instead of a DataDome challenge.
- The native audio check remains only as a fallback if a device still receives a challenge.

## wat3rsound 0.2.5 beta

- 0.2.4 still depended on running JavaScript inside the challenge WebView, which was not working on the affected device. 0.2.5 removes the WebView check completely.
- The tweak fetches the challenge page natively, reads `captchaAudioChallengePath` and the check parameters, and plays the six digits with `AVPlayer`.
- Typing the code sends a direct GET to `/captcha/check` with `ddCaptchaResponse`. The returned `datadome` cookie is stored for `.soundcloud.com`, and sign-in retries immediately.
- This avoids DataDome's JavaScript, the “Verifying device” page, and the dead WebView buttons entirely.
- The pre-patched IPA at `ipas/SoundCloud-2.7.2-wat3rsound.ipa` was rebuilt with the 0.2.5 dylib. If you use the IPA, reinstall this IPA; Cydia updates do not replace the dylib embedded in an already-installed IPA.

## wat3rsound 0.2.4 beta

- 0.2.3 still froze some devices on DataDome's "Verifying device" page. 0.2.4 stops trying to run DataDome's 644 KB renderer at all.
- The tweak now injects a small audio form into the real challenge page. It reads `captchaAudioChallengePath` from the page, plays the six digits, sets `window.captchaResponse` and calls the page's own `window.captchaCallback()`.
- The media query `ct.captcha-delivery.com` is answered with an empty script, so iOS 6 never tries to parse the modern DataDome bundle. The form has its own Play, Verify and Reload controls.
- On success, DataDome's callback posts the `datadome` cookie to the parent page; the tweak stores it for `.soundcloud.com` and retries sign-in.

## wat3rsound 0.2.3 beta

- 0.2.2 still left some devices on DataDome's "Verifying device" page with dead buttons because evaluating the 644 KB ES5 challenge script directly blocked the WebView main thread. 0.2.3 serves the script to the page through a base64 data URL, so WebKit loads and parses it asynchronously.
- Injection now starts on a 3-second timer even if the page never fires its load event, checks for the rendered captcha, and retries up to 10 times. Cancel and Continue stay native navigation-bar buttons.
- If the visual puzzle does not appear, tap the audio button, play the six digits, and tap Verify.

## wat3rsound 0.2.2 beta

- The DataDome challenge page ships modern JavaScript that iOS 6 WebKit cannot parse, which left the page on "Verifying device" with dead buttons. The tweak now loads an ES5 build of the challenge script (Babel, iOS 6 target) plus Promise, Set, Array.from, Object.assign and crypto/performance shims, then runs it in the real challenge page so the captcha renders.
- When the audio challenge is solved, the page posts its `datadome` cookie. The tweak catches that cookie, stores it for `.soundcloud.com`, closes the browser, and retries sign-in on the same connection.
- Use the **audio** button if the visual puzzle does not load. Enter all six digits and tap Verify. **Cancel** and **Continue** now work.
- Two-factor accounts are still not handled.

## wat3rsound 0.2.1 beta

- The old `POST /oauth2/token` password grant is dead (`unsupported_grant_type`). The tweak now signs in with `POST https://api-auth.soundcloud.com/sign-in`, using the current browser signature, CSRF token, device id and user agent.
- After sign-in it calls `POST /oauth/authorize` with PKCE, reads the `redirect_uri`, extracts the authorization code, and exchanges it at `POST https://secure.soundcloud.com/oauth/token`.
- If SoundCloud returns its DataDome captcha, the tweak opens the challenge in an in-app browser. Solve it there and tap **Continue**; the login retries on the same Wi-Fi or cellular connection.
- The resulting token is applied to `SCSoundCloudAPIAuthentication` and saved to the app's `NSUserDefaults` and `/var/mobile/Documents/wat3rsound.json`.
- Two-factor accounts are not handled yet.
- Install either the **SoundCloud 2.7.2 (wat3rsound)** Cydia package (it depends on the tweak and installs the app), or sideload the pre-patched IPA at `ipas/SoundCloud-2.7.2-wat3rsound.ipa`.

## FutiOS 1.7.0

- **iOS 5 support is deprecated and removed.** The package now requires iOS 6.0 or later (`firmware (>= 6.0)`, `MinimumOSVersion 6.0`) and is built with the iOS 6.0 deployment target.
- Removed the `FTCompat` iOS 5 runtime shims and the iOS 5 compatibility call from `main.m`.
- Old FutiOS packages that advertised iOS 5 support were removed from the Cydia source so iOS 5 devices do not fall back to a crashing build.
- iOS 6 keeps the bundled-root plus system-root TLS fallback.

## watint3rest 1.0.8

- The 1.0.7 log still crashed in `checkUnseenNotificationCountWithSuccess:andFailure:`, but inside its asynchronous completion block. A method-level `@try` cannot catch that block after the method returns.
- 1.0.8 skips `checkUnseenNotificationCountWithSuccess:andFailure:`, `loadRecentContactsWithBlock:`, `clearUnseenMessageCountWithSuccess:failure:` and `backgroundUpdateBadgeCountWithCompletion:` so their completion blocks never run.
- The array getter guards remain. It still does not modify requests.

## watint3rest 1.0.7

- The 1.0.6 crash log moved from `suggestedInterests` to `checkUnseenNotificationCountWithSuccess:andFailure:`. That confirms the 1.0.6 guard worked, but Pinterest has multiple response parsers that abort on the same account data.
- 1.0.7 guards the `CBLActiveUser` array getters and notification/contact methods, plus the `CBLPinterestClient` completion paths.
- It logs the exception name and reason before returning an empty mutable array. It still does not modify requests.

## watint3rest 1.0.6

- The crash log from 1.0.5 (no hooks loaded) shows the crash is inside Pinterest's `-[CBLActiveUser suggestedInterests]`, not in watint3rest.
- 1.0.6 installs an uncaught-exception logger and catches exceptions from `suggestedInterests`, returning an empty array instead of aborting.
- It does not modify requests. If Pinterest still crashes, the `[wat3ruse] uncaught ...` syslog line will contain the exception reason.

## watint3rest 1.0.5

- Diagnostic build with no hooks at all. Use this to check whether Pinterest still crashes when watint3rest only loads and does nothing. It does not modify requests.

## watint3rest 1.0.4

- Removes the `NSURLConnection` hooks and request copying that were still present in 1.0.3.
- Only hooks `NSMutableURLRequest` URL and User-Agent setters.
- Skips API, `/resource/`, `/v3/`, `/secure/`, `/api/`, `/oauth`, `/login`, `/signup` and `/register` paths.
- Leaves non-GET/HEAD, body-bearing and authorized requests untouched.

## watint3rest 1.0.3
- Narrowed the tweak after login crashes on 1.0.2. It now only adjusts safe Pinterest web GET/HEAD requests.
- Leaves `api.pinterest.com`, `/resource/`, `/v3/`, `/secure/`, `/api/` and `/oauth` paths untouched.
- Leaves every POST/PUT request and every request with an `Authorization` header or body untouched.
- Removed the shared cookie-policy override.
- Logs adjusted requests to syslog with the `[wat3ruse]` prefix.

## watint3rest 1.0.2

- Targets the Pinterest app (`pinterest`) on iOS 6.
- Rewrites `http://` Pinterest and pinimg web page URLs to HTTPS before the request is sent.
- Sends an iPhone Safari User-Agent for web content.
- Leaves `api.pinterest.com` requests alone so the app's OAuth signature and login/signup flow stay valid.
- Kept the shared cookie store on `Always`; this was removed in 1.0.3.

## FutiOS 1.6.4

- Diagnostic build: all custom TLS handling is removed. `NSURLConnection` uses iOS's normal certificate validation. Use this to confirm whether the crash is in the custom trust code or elsewhere.

## FutiOS 1.6.3

- Stops FutiOS from handling the server-trust challenge on iOS 5 at all; `NSURLConnection` now uses its own default TLS validation there. This avoids the custom `useCredential`/default-handling path that crashed on iOS 5.
- iOS 6 keeps the bundled-root plus system-root fallback.
- Requires user-installed root profiles on iOS 5 if the system trust store lacks a root.

## FutiOS 1.6.2

- Fixes the direct launch/load crash introduced in 1.6.1 on iOS 5. The iOS 5 path no longer sets custom anchor arrays or calls default authentication handling; it evaluates the server trust with the system trust store and uses the resulting credential.
- Keeps the bundled-root and system-root fallback on iOS 6.
- Logs `[FutiOS] TLS <host> system status=<n> result=<n>` on iOS 5.

## FutiOS 1.6.1

- Fixes `NSURLErrorDomain -1012` on iOS 5 emulators and devices with user-installed root profiles. The TLS handler now lets iOS use its system trust store in addition to the bundled roots, and falls back to default handling instead of cancelling the authentication challenge.
- Logs `[FutiOS] TLS <host> anchors=<n> status=<n> result=<n>` to syslog for diagnosis.

## FutiOS 1.6.0

- Runs on iOS 5.0 and later. The deployment target and `MinimumOSVersion` are now 5.0.
- Adds runtime compatibility shims for iOS 5: array and dictionary subscripting, and a refresh button fallback for screens that use `UIRefreshControl` on iOS 6.
- Keeps the same armv7 build and package ID, so iOS 6 users update normally.
- Uses the iOS 6.1 SDK with `LC_VERSION_MIN_IPHONEOS 5.0`; `UIRefreshControl` is the only weak-linked UIKit class.

## FutiOS 1.5.8

- Club transfers now come from ESPN's soccer transactions feed. The app tries the current season first, then the previous two seasons, so the latest available window is shown.
- Club and nation trophies now come from SofaScore's team achievements endpoint instead of Wikipedia.
- Removed the Wikipedia scraping path for transfers and trophies; the screens now show clear ESPN or SofaScore error messages instead of silently failing.

## FutiOS 1.5.7

- First ESPN/SofaScore migration build; superseded by 1.5.8 because SofaScore exposes trophies at `/team/{id}/achievements`, not `/trophies`.

## FutiOS 1.5.6

- Tapping a followed club or nation now opens a full profile instead of going straight to its schedule.
- Profile sections: Overview, News, Matches, Table, Stats, Transfers, Squad and Trophies.
- Overview shows league, standing, record, form, next match and venue.
- Table switches between the club's own league and the Champions League, and highlights the selected club.
- Stats and Squad come from ESPN; Transfers and Trophies fall back to Wikipedia season and club pages when ESPN has no data.

## FutiOS 1.5.5

- Follow national teams as well as clubs from the + button. Search results are split into Nations and Clubs, and a followed nation shows every international match, not just one tournament.
- Scores now pins followed teams' matches first, then all national-team matches, followed by the normal league sections.
- Added a Nations list under Follow > Discover and a Nations section in Tables, covering the Nations League, World Cup, European Championship, Copa América, Gold Cup, qualifiers, women's competitions and international friendlies.
- Match lineups now load for clubs outside the main mapped leagues. Unmapped ESPN events fall back to the `all` summary endpoint.
- Restores the iOS 6.1 SDK and cctools linker used by 1.5.1. This fixes the launch crash in 1.5.2.
- Match pages show the home club crest on the left and the away club crest on the right, with both club names underneath.
- The score sits in the middle, and each club's goalscorers are listed under that club with the minute (penalties and own goals are marked).
- The Scores tab has arrows and swipe navigation for going back a day. Older scores are fetched only when you go past yesterday.

## Structure

- `screenrecorder/` — Theos source for watcord3r
  - `Tweak.x`, `WRScreenRecorder.{h,m}`, `WROverlay.{h,m}` — SpringBoard tweak
  - `app/` — watcord3r app (programmatic iOS 6 UI, icons, `Info.plist`)
  - `Makefile`, `control`, `WRScreenRecorder.plist`, `build_linux.sh`
- `futios/` — Theos source for FutiOS (ESPN scores/tables client, programmatic iOS 5/6 UI, bundled Let's Encrypt roots, icons, `build_linux.sh`)
- `pinterestfix/` — Theos tweak source for watint3rest
- `wat3rsound/` — Theos tweak source for wat3rsound
- `soundcloud-ipa/` — decrypted SoundCloud 2.7.2 IPA, extracted app and IPA injection build
- `debs/` — `.deb` packages installed by Cydia
- `ipas/` — pre-patched IPAs (not installed by Cydia)
- `CydiaIcon.png` — 256×256 repo source icon shown in Cydia
- `Packages` / `Packages.bz2` / `Packages.gz` — Cydia index generated with `dpkg-scanpackages`
- `Release` — release metadata

## Add the repo in Cydia

1. Sources → Edit → Add → `https://ryutadpole1.github.io/watr3po/`
2. Install **watcord3r**, **FutiOS**, or **watint3rest**
3. Respring SpringBoard after installing watcord3r so MobileSubstrate loads the tweak and the app icon appears.

## Using watcord3r

- Open **watcord3r** from the Home screen. The app has Start Recording, Stop & Save, and Cancel (with confirmation), an elapsed timer, and the last recording path.
- Tap **Start Recording**, then press the Home button. Recording starts after a one-second countdown so the toast is not captured.
- Stop from the app, or tap the **status bar**. A **Save / Discard** panel appears after capture has stopped, so it is not in the video. Save finalizes the MP4; Discard deletes it. If you do nothing, it auto-saves after 15 seconds.
- Videos are H.264 `.mp4` in the Camera Roll. If SpringBoard cannot write to the Camera Roll, the file is kept in `/var/mobile/Media/DCIM/100APPLE`, `/var/mobile/Library/WRScreenRecorder`, or `/tmp/WRScreenRecorder` (the toast shows the directory).

The app and tweak share state through `CFPreferences` and Darwin notifications. The recorder runs in SpringBoard so it can capture the whole display with `CARenderServerRenderDisplay` and encode with `AVAssetWriter`; no private headers are required.

## Using watint3rest

- Install the package and launch Pinterest. MobileSubstrate loads the tweak only inside the `pinterest` app.
- The tweak rewrites Pinterest web HTTP URLs to HTTPS, adds a modern iPhone Safari User-Agent and headers for web content, keeps cookies enabled, and does not alter signed API calls.
- If Pinterest is already running when the package is installed, close it from the app switcher and reopen it.

## Using FutiOS

FutiOS has four tabs:

- **Scores** — Yesterday / Today / Tomorrow, grouped by league, with live scores. Use the arrows or swipe right to go back a day; older scores load only when you go past yesterday. Pull to refresh; it also refreshes every 30 seconds.
- **Follow** — follow clubs with the + button, see their next fixtures and recent results, page back through older results, and swipe to remove them. **Random league matches** shuffles a league and date for a quick look around.
- **Tables** — choose a league and view its current standings.
- **Info** — version and credits.

Tap a match to see both club crests, the club names, the score in the middle, and the goalscorers under each club, followed by goals, cards and substitutions, both lineups with formations and substitutes, team stats, venue and attendance. Tap any player on the pitch or bench for their profile, stats, career and recent matches. Player photos and match ratings come from SofaScore; fallback photos are used only when SofaScore has no image. If ESPN has not published lineups yet, the app says so instead of showing an empty section. Data comes from ESPN's public soccer API. FutiOS is unofficial and is not affiliated with ESPN, FotMob, or any league. It bundles the Let's Encrypt, GTS and GlobalSign roots it needs because the iOS 5/6 trust store predates them.

## Repo icon

`CydiaIcon.png` at the repo root is the source icon Cydia shows next to the repo. It is a 256×256 PNG; replace it with any square image and refresh Sources to update it.

## Building

### macOS

Requires Xcode, Theos, and an SDK that still ships armv7 slices:

```
cd screenrecorder
make package FINALPACKAGE=1
```

### Linux

`ld64.lld` cannot link armv7 Mach-O, so use the cctools `ld64` that ships with the Theos Linux toolchain. watcord3r targets iOS 6.0; FutiOS targets iOS 5.0. Both use the iOS 6.1 SDK:

```
# Theos toolchain provides clang and cctools ld64-609.
# SDK: $THEOS/sdks/iPhoneOS6.1.sdk
cd screenrecorder
./build_linux.sh
```

FutiOS is an app-only build:

```
cd futios
./build_linux.sh
```

`build_linux.sh` builds the tweak and the app with `TARGET_STRIP=: TARGET_CODESIGN=`, signs both with `ldid -S`, and builds the `.deb` with `dpkg-deb -Zgzip --root-owner-group` (iOS 6's dpkg cannot read xz; Theos' `make package` hangs in `fakeroot-sysv` here). The Makefiles select the 6.1 SDK and cctools `ld`; watcord3r produces `LC_VERSION_MIN_IPHONEOS 6.0`, while FutiOS produces `LC_VERSION_MIN_IPHONEOS 5.0`. Do not strip before signing: `llvm-strip` leaves an overlapping `LC_CODE_SIGNATURE` that `ldid` cannot replace.

## ⚠️ Token safety

GitHub token was used for initial setup. It has been removed from this repo.
