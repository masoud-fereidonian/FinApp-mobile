# FinApp Mobile

Mobile clients for FinApp.

The first baselines are native mobile shells around the deployed FinApp web app:

- App URL: `https://d34q2dpa1c89sh.cloudfront.net`
- Auth: existing AWS Cognito login flow
- API/data: existing FinApp API Gateway, Lambda, and Aurora PostgreSQL backend
- Banking: existing Plaid flow through the FinApp backend

## Android APK

The repo includes a GitHub Actions workflow that builds a debug APK on every push to `main`.

1. Open the repository in GitHub.
2. Go to **Actions**.
3. Open the latest **Build Android Debug APK** run.
4. Download the `FinApp-mobile-debug-apk` artifact.
5. Install `app-debug.apk` on an Android device with sideloading enabled.

## Local Android Studio

Open this folder in Android Studio and let it sync Gradle. Then run:

```powershell
gradle assembleDebug
```

The APK will be created at:

```text
app/build/outputs/apk/debug/app-debug.apk
```

## iPhone App

The `ios/` folder contains a SwiftUI `WKWebView` app target for FinApp. The GitHub Actions workflow builds an unsigned iOS Simulator app on every push to `main`.

1. Open the repository in GitHub.
2. Go to **Actions**.
3. Open the latest **Build iOS Simulator App** run.
4. Download the `FinAppMobile-ios-simulator-app` artifact.

Real iPhone installation requires Apple code signing. To produce a device-installable IPA or TestFlight build, configure an Apple Developer Team ID, signing certificate, provisioning profile, and bundle identifier for `com.finapp.mobile`.

## Local Xcode

Open `ios/FinAppMobile.xcodeproj` in Xcode on macOS, select the `FinAppMobile` scheme, then run it on an iPhone simulator.

## Next Native Milestones

- Replace WebView shell with native dashboard screens.
- Add native Cognito auth session handling.
- Add native Plaid Link Android and iOS SDKs.
- Add biometric unlock.
- Add push notifications for sync/review reminders.
