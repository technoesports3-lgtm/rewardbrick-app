# RewardBrick App

## Integrations

- **Google ads:** Android app placements use AdMob, not AdSense. Debug builds use Google's test app/ad unit IDs. For production, provide `ADMOB_APP_ID`, `ADMOB_REWARDED_AD_UNIT_ID`, and `ADMOB_BANNER_AD_UNIT_ID` from your own AdMob account.
- **Push notifications:** The app reads the public OneSignal App ID from the backend so its device subscriptions use the same OneSignal app as admin sends. A build-time `--dart-define=ONESIGNAL_APP_ID=<your-app-id>` is only used if the backend config endpoint is unavailable. The first signed-in app launch asks for permission and opts the device into push subscriptions. Configure platform push credentials in OneSignal before sending production pushes.
- **Offer links:** Admin-managed tasks can use auto-detection, force Google Play Store, or force browser routing. Play Store URLs open the Play Store app when available and fall back to the HTTPS listing.
- **Images:** Upload poster/task/affiliate images from the backend admin panel to Cloudinary; the backend signs uploads and never exposes the Cloudinary API secret.

The Android and iOS launcher icons use the RewardBrick logo in `assets/illustrations/rewardbrick_logo.png`.

For a Play Store release, create and protect your upload keystore, then put its local-only values in `android/key.properties` (that file and keystore files are git-ignored). `storeFile` is relative to the `android` directory (for example, `app/upload-keystore.jks`):

```properties
storePassword=<keystore-password>
keyPassword=<key-password>
keyAlias=<key-alias>
storeFile=<path-relative-to-android-directory>
```

Set `ADMOB_APP_ID` in the build environment and pass `--dart-define=ADMOB_REWARDED_AD_UNIT_ID=<id>` and `--dart-define=ADMOB_BANNER_AD_UNIT_ID=<id>` to `flutter build appbundle`. Release builds use the upload key from `android/key.properties`; do not publish a debug-signed build. Passing the OneSignal App ID is optional because the app can load it from the backend.

The backend integration variables and admin setup are documented in the backend's `ADMIN_PANEL.md`.

## Device security and sign-in setup

- On Android, startup and every foreground return check the Developer options and USB debugging system flags. If either is enabled (or the native check cannot be completed), RewardBrick stays locked and offers the relevant Android Settings screen. Disable both to continue.
- Accounts are bound on the backend at first successful email/password or verified Google sign-in. The binding is serialized in a database transaction; another device receives `DEVICE_MISMATCH`. Device changes require a support/admin reset.
- Access and rotating refresh tokens are stored with `flutter_secure_storage`; the PostgreSQL backend persists hashed refresh tokens and revocation state. The startup security gate is Android-specific; other Flutter targets continue without Android system-setting checks.

Before deploying the backend:

1. Configure a persistent `AUTH_JWT_SECRET` with at least 32 characters. Generate one locally with `node -e "console.log(require('crypto').randomBytes(48).toString('base64url'))"` and store it only in the backend host's secret environment.
2. Set `GOOGLE_CLIENT_ID` to the Google **Web OAuth client ID** used as the ID-token audience. Configure the matching client in Android/Google Sign-In; if it is not supplied by `google-services.json`, pass `--dart-define=GOOGLE_SERVER_CLIENT_ID=<web-client-id>` when building/running Flutter.
3. Deploy against the existing PostgreSQL `users` table. Backend startup creates the session/security tables and indexes; it also requires unique case-insensitive user emails.
4. Build and verify with `npm run build` in `rewardbrick-backend`, then `flutter analyze` and `flutter test` in `rewardbrick_app`. Test first-bind login, same-device relogin, rejection from a second device, token refresh/logout, and the Android settings gate on a physical test device.
