# TradeLink iOS — Zero-Mac Cloud Build via Codemagic

This folder is a complete, App Store–ready native iOS wrapper for **https://tradelink-now.vercel.app/** configured to build, sign, and upload to **TestFlight / Apple App Store** completely in the cloud using **Codemagic** (no local Xcode install required).

## What’s Included
- **`TradeLinkApp/`** — Native SwiftUI + `WKWebView` iOS app with:
  - 14-language voice search & dictation permissions (`NSMicrophoneUsageDescription`, `NSSpeechRecognitionUsageDescription`)
  - Camera & photo library permissions for job scoping & pro galleries
  - Native pull-to-refresh, haptic feedback bridge, native iOS Share Sheet bridge, cobalt loading bar, and offline recovery view
  - 1024×1024 opaque TradeLink App Icon (`Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png`)
- **`project.yml`** — XcodeGen spec that automatically generates a valid `TradeLink.xcodeproj` on Codemagic’s macOS runner
- **`codemagic.yaml`** — Automated cloud build, Apple code signing, build-number increment, and TestFlight upload

---

## 5-Minute Setup to Publish via Codemagic (No Xcode Needed)

### Step 1: Push this folder to a GitHub repository
Create a new GitHub repo (e.g., `tradelink-ios`) and upload/push all files from this folder.

### Step 2: Create your App ID & App Store Connect App
1. Sign in to **Apple Developer Portal** (`developer.apple.com/account`):
   - Go to **Certificates, Identifiers & Profiles → Identifiers → `+` → App IDs → App**.
   - Register Bundle ID: `app.tradelink.ios` *(or your own reverse-domain Bundle ID, e.g. `com.yourdomain.tradelink` — if you change it, update `bundle_identifier` and `BUNDLE_ID` in `codemagic.yaml`)*.
2. Sign in to **App Store Connect** (`appstoreconnect.apple.com`):
   - Go to **Apps → `+` → New App**, select **iOS**, enter **TradeLink**, choose your Bundle ID.
   - Open **App Information** and copy your numeric **Apple ID** (e.g., `6738123456`).
   - Replace `APP_STORE_APPLE_ID: 0000000000` in `codemagic.yaml` with that number.

### Step 3: Generate an App Store Connect API Key
1. In **App Store Connect → Users and Access → Integrations → App Store Connect API**, click **`+`**.
2. Name it `Codemagic`, role **App Manager** (or **Admin**), and click **Generate**.
3. Download the `.p8` key file and note the **Key ID** and **Issuer ID**.

### Step 4: Connect Codemagic & Build!
1. Sign in at **`codemagic.io`** with GitHub and add your `tradelink-ios` repository.
2. Go to **Teams → Personal Account → Integrations → Developer Portal → Connect**, upload your `.p8` key + Key ID + Issuer ID, and name the integration **`codemagic`**.
3. Open your `tradelink-ios` app in Codemagic → select **`TradeLink iOS App Store Release`** (`codemagic.yaml`) → click **Start new build**.

Codemagic’s cloud Mac will automatically:
1. Generate `TradeLink.xcodeproj` via XcodeGen
2. Fetch your Apple signing certificate & provisioning profile
3. Compile and sign `TradeLink.ipa`
4. Upload it straight to **TestFlight** so you can install TradeLink on your iPhone immediately and submit to the Apple App Store!
