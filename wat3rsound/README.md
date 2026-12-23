# wat3rsound (beta)

Experimental iOS 6 fix for the official **SoundCloud 2.7.2** app.

SoundCloud retired the v1 API and the password OAuth grant this client uses.
The app still opens, but login, feeds, search, playback and likes fail. This
tweak is an original, small compatibility layer:

- rewrites `api.soundcloud.com` v1 calls to `api-v2.soundcloud.com`;
- maps the common `/me/...`, search, stream and like/repost paths;
- injects a manual Client ID and OAuth token into requests;
- unwraps v2 `collection` responses into the arrays the old client expects;
- adds `stream_url` values from v2 transcodings so playback can start;
- returns `isAuthenticated = YES` when a token is configured.

It is a beta. It was built without the SoundCloud 2.7.2 binary or an iOS 6
device, so some screens and playback paths may still fail. No third-party
tweak code or binary is included.

## Configure credentials

Create `/var/mobile/Documents/wat3rsound.json`:

```json
{
    "client_id": "your-client-id",
    "oauth_token": "your-oauth-token",
    "user_id": "your-numeric-user-id"
}
```

The package creates `/var/mobile/Documents/wat3rsound.json` with empty values on install. Edit it with iFile/Filza or SSH, fill in the three values, and relaunch SoundCloud.

`client_id` is the `client_id=` value in current SoundCloud web player
requests. `oauth_token` is the `Authorization: OAuth ...` value from the same
session. `user_id` is your numeric SoundCloud account id; it is needed for the
`/me/...` mappings. The tweak also reads `SC_ActiveClientID`,
`SC_SavedOAuthToken` and `SC_SavedOAuthUserID` from the app's preferences if
they exist.

If credentials are missing, the tweak shows an alert after launch and logs
`[wat3rsound]` lines to syslog.

## Build

The source is `wat3rsound.m`. A Theos Makefile is included:

```sh
make package
```

There is also a direct clang build script for Linux:

```sh
THEOS_TOOLCHAIN=/path/to/theos/toolchain/linux/iphone/bin \
IOS_SDK=/path/to/iPhoneOS.sdk \
./build_linux.sh
```

The script signs the dylib with `ldid` and writes a gzip-compressed deb to
`packages/`.
