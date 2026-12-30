# Deployment Guide

Automated store deployments are defined in [`.github/workflows/cd.yml`](../.github/workflows/cd.yml). All five platform jobs (`deploy-web`, `deploy-windows`, `deploy-android`, `deploy-macos`, and `deploy-ios`) run independently in parallel on GitHub-hosted runners.

## Release Trigger Matrix

The workflow triggers on pushes to `main` and on semantic version tags (`vX.Y.Z`) pointing to `main`:

| Platform | Job | Push to `main` | Tag `vX.Y.Z` on `main` | Target |
| --- | --- | --- | --- | --- |
| Web | `deploy-web` | Skipped | Deploys | Firebase Hosting (`live` channel) |
| Windows | `deploy-windows` | Skipped | Deploys | Microsoft Store (MSIX publish) |
| Android | `deploy-android` | Deploys | Deploys | Google Play (`internal` on `main`, `production` on tags, status `completed`) |
| macOS | `deploy-macos` | Deploys | Skipped | App Store Connect / TestFlight (`.pkg`) |
| iOS | `deploy-ios` | Deploys | Skipped | App Store Connect / TestFlight (`.ipa`) |

### Build Numbers

Android, macOS, and iOS CI jobs override Flutter's `--build-number` with `1000000 + GITHUB_RUN_NUMBER` so every workflow run produces a strictly increasing build number across `main` pushes and release tags. See [ADR 0001: Use CI-Derived Monotonic Build Numbers for Store Deployments](adr/0001-ci-monotonic-build-numbers.md) for the rationale and consequences.

## GitHub Secrets

Configure the following secrets in GitHub (**Settings → Secrets and variables → Actions**).

### Android (Google Play)

Repository secrets (**Settings → Secrets and variables → Actions → Secrets**):

| Secret Name | Format | Purpose |
| --- | --- | --- |
| `ANDROID_STORE_KEY_PROPERTIES` | Raw text (`.properties`) | Written to `android/key.properties` to configure Gradle release signing (`storePassword`, `keyPassword`, `keyAlias`, `storeFile`). |
| `GOOGLE_PLAYSTORE_JKS_BASE64` | Base64 (single line) | Decoded to `android/GooglePlaystore.jks`, the release/upload keystore used to sign the `.aab`. |

Repository variables (**Settings → Secrets and variables → Actions → Variables**):

| Variable Name | Format | Purpose |
| --- | --- | --- |
| `GCP_WORKLOAD_IDENTITY_PROVIDER` | Resource name | Full Workload Identity Provider resource name (`projects/<PROJECT_NUMBER>/locations/global/workloadIdentityPools/<POOL_ID>/providers/<PROVIDER_ID>`) used by `google-github-actions/auth`. |
| `GCP_SERVICE_ACCOUNT` | Email | Google Cloud service account email impersonated via Workload Identity Federation to upload the `.aab` to Google Play. |

Example structure for `ANDROID_STORE_KEY_PROPERTIES`:

```properties
storePassword=<keystore-password>
keyPassword=<key-password>
keyAlias=<key-alias>
storeFile=../GooglePlaystore.jks
```

`storeFile` is resolved relative to `android/app/build.gradle.kts`, so `../GooglePlaystore.jks` points to `android/GooglePlaystore.jks` created by the workflow.

### iOS and macOS (App Store Connect / TestFlight)

All seven Apple secrets are **team-scoped** rather than app-specific. If you maintain multiple apps under the same Apple Developer Team, you can store these as **GitHub organization secrets** and reuse them across repositories.

| Secret Name | Format | Used By | Purpose |
| --- | --- | --- | --- |
| `APP_STORE_CONNECT_API_KEY_P8` | Raw text (PEM `.p8`) | iOS, macOS | Contents of `AuthKey_<KEY_ID>.p8` used by `xcodebuild` and `xcrun altool`. |
| `APP_STORE_CONNECT_API_KEY_ID` | Raw text | iOS, macOS | Key ID of the App Store Connect API key. |
| `APP_STORE_CONNECT_ISSUER_ID` | Raw text (UUID) | iOS, macOS | Issuer ID shown at the top of the App Store Connect API Keys page. |
| `APPLE_DISTRIBUTION_CERT_P12_BASE64` | Base64 (single line) | iOS, macOS | Exported `Apple Distribution` certificate (with private key) in PKCS#12 (`.p12`) format. |
| `APPLE_DISTRIBUTION_CERT_PASSWORD` | Raw text | iOS, macOS | Password protecting the exported `Apple Distribution` `.p12` file. |
| `MAC_INSTALLER_CERT_P12_BASE64` | Base64 (single line) | macOS | Exported `Mac Installer Distribution` certificate (with private key) in PKCS#12 (`.p12`) format, required to sign the `.pkg`. |
| `MAC_INSTALLER_CERT_PASSWORD` | Raw text | macOS | Password protecting the exported `Mac Installer Distribution` `.p12` file. |

### Web and Windows Summary

Existing tag-only deployment jobs use the following secrets:

| Platform | Secret Name | Format | Purpose |
| --- | --- | --- | --- |
| Web | `FIREBASE_SERVICE_ACCOUNT_NWT_READING` | Raw text (JSON) | Firebase service account credentials for `FirebaseExtended/action-hosting-deploy`. |
| Windows | `MICROSOFT_PARTNER_CENTER_ENTRA_TENANT_ID` | Raw text (UUID) | Microsoft Entra tenant ID for `msstore reconfigure`. |
| Windows | `MICROSOFT_PARTNER_CENTER_CLIENT_ID` | Raw text (UUID) | Microsoft Entra application (client) ID for `msstore reconfigure`. |
| Windows | `MICROSOFT_PARTNER_CENTER_CLIENT_SECRET` | Raw text | Client secret for the Microsoft Entra application. |
| Windows | `MICROSOFT_PARTNER_CENTER_SELLER_ID` | Raw text | Partner Center seller ID for `msstore reconfigure`. |

## One-Time Store Console Setup

### Google Play Setup

1. **Create a service account in Google Cloud**
   - Open Google Cloud Console and select (or create) the project linked to your Google Play Developer account.
   - Enable the **Google Play Android Developer API** and **IAM Service Account Credentials API** (**APIs & Services → Library**).
   - Navigate to **IAM & Admin → Service Accounts** and click **Create Service Account**.
   - Give it a descriptive name (for example, `github-play-deploy`) and complete creation without creating a JSON key.

2. **Configure Workload Identity Federation (keyless)**
   - Navigate to **IAM & Admin → Workload Identity Federation** and create a pool (for example, `github-actions`) with an OIDC provider for GitHub (`https://token.actions.githubusercontent.com`).
   - Map `google.subject=assertion.sub` and `attribute.repository=assertion.repository`, and restrict the attribute condition to `searchwork/nwt-reading` (or your allowed repositories).
   - Grant the pool principal for `attribute.repository/searchwork/nwt-reading` the **Workload Identity User** role (`roles/iam.workloadIdentityUser`) on the service account.
   - Save the provider resource name as `GCP_WORKLOAD_IDENTITY_PROVIDER` and the service account email as `GCP_SERVICE_ACCOUNT` in GitHub Actions Repository Variables.

3. **Grant API access in Google Play Console**
   - Open **Google Play Console → Users and permissions**.
   - Click **Invite new users** and enter the service account email address.
   - Grant app permissions for this app (or account-level permissions if shared) with at least:
     - **Release to production, exclude devices, and use Play App Signing**
     - **Release apps to testing tracks**
     - **View app information and download bulk reports (read-only)**
   - Click **Invite user** and confirm.

4. **Encode the upload keystore**
   - Encode your existing Google Play upload/release keystore (`.jks`) as a single-line base64 string:

     ```bash
     base64 -i path/to/GooglePlaystore.jks | tr -d '\n'
     ```

   - Save the output as `GOOGLE_PLAYSTORE_JKS_BASE64`, and save the matching Gradle signing properties as `ANDROID_STORE_KEY_PROPERTIES`.

### Apple App Store Connect Setup

1. **Create an App Store Connect API key**
   - Sign in to **App Store Connect → Users and Access → Integrations → App Store Connect API**.
   - Under **Team Keys**, click **Generate API Key** (or **+**).
   - Enter a descriptive name and assign the **App Manager** role.
   - Download the `.p8` private key file immediately (Apple only allows downloading it once).
   - Save the following values to GitHub Secrets:
     - `APP_STORE_CONNECT_API_KEY_P8`: raw contents of the downloaded `.p8` file.
     - `APP_STORE_CONNECT_API_KEY_ID`: the Key ID shown in the table.
     - `APP_STORE_CONNECT_ISSUER_ID`: the Issuer ID shown at the top of the page.

2. **Create and export signing certificates (macOS)**
   - Open **Keychain Access** on a Mac signed into your Apple Developer Team (`<TEAM_ID>`), or create the certificates in **Apple Developer → Certificates, Identifiers & Profiles** and install them into your login keychain.
   - Ensure you have both certificates with their private keys:
     - **Apple Distribution** (used by both `deploy-ios` and `deploy-macos`)
     - **Mac Installer Distribution** (used by `deploy-macos` to sign the installer `.pkg`)
   - In **Keychain Access → My Certificates**, right-click **Apple Distribution** → **Export**, choose **Personal Information Exchange (`.p12`)**, and set a strong password. Save the password as `APPLE_DISTRIBUTION_CERT_PASSWORD`.
   - Repeat for **Mac Installer Distribution** and save its password as `MAC_INSTALLER_CERT_PASSWORD`.

3. **Base64-encode the `.p12` certificates**
   - Run the following commands on macOS to produce single-line base64 strings:

     ```bash
     base64 -i path/to/apple_distribution.p12 | tr -d '\n'
     base64 -i path/to/mac_installer.p12 | tr -d '\n'
     ```

   - Save the outputs as `APPLE_DISTRIBUTION_CERT_P12_BASE64` and `MAC_INSTALLER_CERT_P12_BASE64`, respectively.
   - Delete temporary local `.p12` and `.p8` copies once stored in your secret manager and GitHub Secrets.
