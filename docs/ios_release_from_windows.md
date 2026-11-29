# Shipping Yuck! to iOS from Windows (No Mac Required)

This 6-step checklist gets **Yuck!** (`com.zyad.yuck`, App Store Connect App ID `6840601343`, Apple Team ID `UJFJ34QS79`) onto TestFlight and into App Store Review using Codemagic's cloud Macs.

---

## Step 1: Add `GoogleService-Info.plist` for Firebase (`yuck-5e75e`)

1. Open the [Firebase Console](https://console.firebase.google.com/) and select project **`yuck-5e75e`**.
2. Go to **Project settings** (gear icon) -> **Your apps** -> select the iOS app (`com.zyad.yuck`).
3. Download **`GoogleService-Info.plist`** and place it at:
   `ios/Runner/GoogleService-Info.plist`
4. **Important Git note:** `.gitignore` currently ignores `ios/Runner/GoogleService-Info.plist`. Because Codemagic builds from your Git repository, make sure the file is available to the build (for example, force-add it to a **private** repo with `git add -f ios/Runner/GoogleService-Info.plist` or inject it via a Codemagic secret). If it is missing during a build, `codemagic.yaml` will print a warning.

---

## Step 2: Finish RevenueCat iOS Setup & Copy Your `appl_...` Key

1. Open the [RevenueCat Dashboard](https://app.revenuecat.com/) -> your **Yuck!** project -> **Apps & providers** -> **Apple App Store** (`com.zyad.yuck`).
2. Upload your App Store Connect API `.p8` key and enter:
   - **Key ID:** `6TFSKK5CZS`
   - **Issuer ID:** `c979b9b1-e24a-499f-a9c6-2f538135abc8`
3. Copy your **RevenueCat iOS Public API Key** (it starts with `appl_...`). You will store this in Codemagic in Step 3 so it is injected at build time via `--dart-define=REVENUECAT_IOS_KEY=...`.

---

## Step 3: Connect the Repo to Codemagic & Add Secrets

1. Sign in to [Codemagic](https://codemagic.io/) (free tier includes **500 M2 Mac build minutes/month**) and connect your Git repository.
2. Under **Teams / User settings -> Integrations -> App Store Connect**, click **Connect** and upload the same `.p8` API key:
   - **Integration name:** `Yuck_ASC` *(must match `codemagic.yaml`)*
   - **Key ID:** `6TFSKK5CZS`
   - **Issuer ID:** `c979b9b1-e24a-499f-a9c6-2f538135abc8`
3. In your Codemagic app settings -> **Environment variables**, create a group named **`yuck_secrets`** and add:
   - **Variable name:** `REVENUECAT_IOS_KEY`
   - **Value:** `appl_...` *(your RevenueCat iOS public key from Step 2)*
   - **Group:** `yuck_secrets` (mark as Secret)

---

## Step 4: Run the `ios-release` Workflow

1. In Codemagic, start a new build and select the **`ios-release`** workflow from `codemagic.yaml`.
2. Codemagic will automatically:
   - Verify `REVENUECAT_IOS_KEY` is set and starts with `appl_` (and check for `GoogleService-Info.plist`).
   - Run `flutter pub get`, `flutter analyze --no-pub lib test`, and `flutter test --no-pub --exclude-tags integration`.
   - Apply your App Store signing profile for `com.zyad.yuck` (`xcode-project use-profiles`).
   - Build the signed release `.ipa` and upload it directly to **TestFlight**.
3. Once the build finishes, check **App Store Connect -> Yuck! -> TestFlight** (Apple usually finishes processing the build in 5–15 minutes).

---

## Step 5: Complete Apple External Portals & Upload Screenshots

In [App Store Connect](https://appstoreconnect.apple.com/):

1. **Business -> Agreements, Tax, and Banking**:
   - Accept the **Paid Applications Agreement** (required before Apple lets your in-app purchases/subscriptions work).
   - Complete the **W-8BEN** (or applicable tax form) and **Bank** payout details.
2. **App Compliance** (in App Store Connect / App Privacy & Compliance):
   - Complete the **App Privacy** questionnaire, **Age Rating**, and **Digital Services Act / compliance** prompts required for your regions. *(Note: `Info.plist` already declares `ITSAppUsesNonExemptEncryption = false`.)*
3. **Screenshots**:
   - Open your iOS app version page (`1.0 Prepare for Submission`) and upload your **6 iPhone screenshots** (`1320 x 2868` px for 6.9" display) from `store_assets/ios_screenshots/`.

---

## Step 6: Attach the TestFlight Build & Submit for Review

1. In **App Store Connect -> Yuck! -> App Store -> 1.0 Prepare for Submission**:
   - Scroll to the **Build** section, click **+ (Add Build)**, and select the processed TestFlight build from Step 4.
   - Confirm your **In-App Purchases / Subscriptions** are attached to this version if prompted, and verify **App Review Information** (demo instructions if needed).
2. Click **Save**, then click **Add for Review** (and **Submit to App Review** on the confirmation screen).
