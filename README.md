# FinApp Mobile

Mobile clients for FinApp.

Android uses a WebView. CashVoya for iPhone uses SwiftUI and the existing production Cognito and CashVoya API endpoints.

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

## CashVoya for iPhone

Open `ios/FinAppMobile.xcodeproj` in Xcode on macOS. Select the FinAppMobile scheme and an iPhone running iOS 16 or newer. For a physical phone, select your team under Signing & Capabilities and use an available bundle ID. The project retains the original `com.finapp.mobile` identifier. Enable Developer Mode on your phone if prompted and run the app.

Choose **Explore with sample data** to try the dashboard offline. This mode reads only the bundled example and disables bank sync. For real accounts, sign in with your CashVoya email and password. The app keeps the ID token in memory and asks you to sign in again after expiration or a cold launch. Returning from the background requires device authentication or a fresh sign-in.

- Overview shows active balances in the dashboard currency. The eye button toggles amount visibility.
- Activity searches payees, categories, account names and notes. Tap a purchase for details.
- Accounts shows each account's activity. Pull to reload saved data, or use Sync bank transactions for linked accounts.
- Profile supports locking and signing out. Registration, password resets, linking a bank and editing data use the website in a separate browser session.

### Build verification

The iOS workflow runs Swift model checks, builds a simulator app and an unsigned device release, and launches the app in an iPhone simulator. It uses no production credentials. The CashVoya-iOS artifact contains both ZIPs. The unsigned device build requires signing before installation. For TestFlight, use a registered app identifier and a distribution team, archive in Xcode and upload through App Store Connect.

Before distributing, verify sign-in and sign-out, refresh, device lock, transaction details and bank sync on a signed test device. Confirm amounts against the same account on the website. Keep banking credentials out of tests, screenshots and source control.
