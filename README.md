# FinApp Mobile

Android-first mobile client for FinApp.

This first baseline is a native Android WebView shell around the deployed FinApp web app:

- App URL: `https://d34q2dpa1c89sh.cloudfront.net`
- Auth: existing AWS Cognito login flow
- API/data: existing FinApp API Gateway, Lambda, and Aurora PostgreSQL backend
- Banking: existing Plaid flow through the FinApp backend

## Build APK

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

## Next Native Milestones

- Replace WebView shell with native dashboard screens.
- Add native Cognito auth session handling.
- Add native Plaid Link Android SDK.
- Add biometric unlock.
- Add push notifications for sync/review reminders.

