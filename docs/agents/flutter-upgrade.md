# Flutter SDK Upgrade Procedure (`flutter-scaffold` Branch)

This repository keeps generated platform scaffolding separated from application customizations on an orphan `flutter-scaffold` branch. Because `main` enforces strict linear history and squash-only pull requests, upgrades apply template deltas with `git cherry-pick --no-commit` instead of `git merge` or manual template edits. Each SDK version is recorded as a single unmodified commit on `flutter-scaffold` so every cherry-pick computes a clean 3-way delta from the previous baseline.

## Branch Structure

- **`flutter-scaffold`**: Orphan branch (no common ancestor with `main`) containing only the unmodified output of:

  ```sh
  flutter create --empty --platforms=android,ios,linux,macos,web,windows --org org.searchwork --project-name nwt_reading --description "Bible reading schedule of the New World Translation for Jehovah's Witnesses." .
  ```

- **`main`**: Contains all application code, localization, assets, CI configuration, and platform customizations across all six supported platforms (`android/`, `ios/`, `linux/`, `macos/`, `web/`, `windows/`).

> Do not change the published store identifiers on `main` to match `flutter create` defaults (`org.searchwork.nwt_reading`, `org.searchwork.nwtReading`, or Windows `nwt_reading`). Keep the unmodified generated defaults on `flutter-scaffold` and preserve the published identifiers on `main` during conflict resolution.

## Upgrade Procedure

Use a single commit per Flutter SDK version on `flutter-scaffold`.

1. Ensure your working tree is clean on `main`, then switch to `flutter-scaffold`:

   ```sh
   git checkout flutter-scaffold
   ```

2. Remove all tracked scaffold files so removed template files are captured cleanly:

   ```sh
   git rm -rf .
   ```

3. Regenerate the clean scaffold using the target Flutter SDK version:

   ```sh
   flutter create --empty --platforms=android,ios,linux,macos,web,windows --org org.searchwork --project-name nwt_reading --description "Bible reading schedule of the New World Translation for Jehovah's Witnesses." .
   ```

4. Stage and commit the unmodified scaffold on `flutter-scaffold`, then push it:

   ```sh
   git add .
   git commit -m "chore(flutter): upgrade flutter-scaffold to Flutter <version>"
   git push origin flutter-scaffold
   ```

5. Create a pull request branch from `main`:

   ```sh
   git checkout main
   git pull origin main
   git checkout -b chore/flutter-<version>
   ```

6. Apply the 3-way delta from `flutter-scaffold` without creating a commit:

   ```sh
   git cherry-pick --no-commit flutter-scaffold
   ```

   If multiple scaffold commits are ever stacked on `flutter-scaffold` since the last upgrade, apply the full commit range instead:

   ```sh
   git cherry-pick --no-commit <previous-scaffold-sha>..flutter-scaffold
   ```

7. Resolve any conflicts using the checklist below.
8. Update the pinned `environment.flutter` version in `pubspec.yaml` to `<version>`.
9. Run local verification:

   ```sh
   ./scripts/check.sh
   ```

10. Commit the upgrade using a Conventional Commit, push the branch, open a pull request to `main`, and squash-merge once CI passes:

    ```sh
    git add .
    git commit -m "chore(flutter): upgrade to Flutter <version>"
    git push -u origin chore/flutter-<version>
    ```

## Conflict-Resolution Checklist

When resolving conflicts after `git cherry-pick --no-commit`, preserve all `main`-only customizations below.

### Android (`android/`)

- `android/app/build.gradle`:
  - Keep `namespace = "org.searchwork.nwtreading"` and `applicationId = "org.searchwork.nwtreading"` (published Google Play ID).
  - Keep `keystoreProperties` loading from `key.properties`, `signingConfigs.release`, and `buildTypes.release.signingConfig signingConfigs.release`.
- `android/app/src/main/AndroidManifest.xml`:
  - Keep `android:label="NWT Reading"`.
  - Keep `android:enableOnBackInvokedCallback="true"`.
- `android/app/src/main/res/`: Keep generated launcher and adaptive icons (configured via `flutter_launcher_icons.yaml`).

### iOS (`ios/`)

- `ios/Runner/Info.plist`:
  - Keep `CFBundleDisplayName` and `CFBundleName` as `NWT Reading`.
- `ios/Runner/Base.lproj/Main.storyboard`:
  - Keep `restorationIdentifier="nwtReading"` on `FlutterViewController`.
- `ios/Runner.xcodeproj/project.pbxproj`:
  - Keep `PRODUCT_BUNDLE_IDENTIFIER = org.searchwork.nwtreading` for the `Runner` target (and `org.searchwork.nwtReading.RunnerTests` for `RunnerTests`).
  - Keep `DEVELOPMENT_TEAM = WB8KT8XJVK` on `Runner` build configurations.
  - Keep `IPHONEOS_DEPLOYMENT_TARGET = 12.0` (unless the new Flutter SDK or plugins require raising it).
- `ios/Runner/Assets.xcassets/AppIcon.appiconset/`: Keep custom launcher icons.

### macOS (`macos/`)

- `macos/Runner/Configs/AppInfo.xcconfig`:
  - Keep `PRODUCT_NAME = NWT Reading`.
  - Keep `PRODUCT_BUNDLE_IDENTIFIER = org.searchwork.nwtreading`.
  - Keep `PRODUCT_COPYRIGHT = Copyright © 2025 SearchWork.org. All rights reserved.`.
- `macos/Runner/Info.plist`:
  - Keep `LSApplicationCategoryType = public.app-category.reference`.
- `macos/Runner.xcodeproj/project.pbxproj`:
  - Keep `DEVELOPMENT_TEAM = WB8KT8XJVK` where configured (`Runner` Profile/Release and `RunnerTests`).
  - Keep `MACOSX_DEPLOYMENT_TARGET = 10.14` (unless the new Flutter SDK or plugins require raising it).
  - Keep `PRODUCT_BUNDLE_IDENTIFIER = org.searchwork.nwtReading.RunnerTests` for `RunnerTests`.
- `macos/Runner.xcodeproj/xcshareddata/xcschemes/Runner.xcscheme`:
  - Keep `BuildableName = "NWT Reading.app"`.
- `macos/Runner/DebugProfile.entitlements` and `macos/Runner/Release.entitlements`:
  - Keep `com.apple.security.app-sandbox = true` in both files.
  - Keep `com.apple.security.cs.allow-jit = true` and `com.apple.security.network.server = true` in `DebugProfile.entitlements`.
- `macos/Runner/Assets.xcassets/AppIcon.appiconset/`: Keep custom launcher icons.

### Linux (`linux/`)

- `linux/CMakeLists.txt`:
  - Keep `set(BINARY_NAME "nwt_reading")`.
  - Keep `set(APPLICATION_ID "org.searchwork.nwtreading")`.
- `linux/my_application.cc`:
  - Keep `"NWT Reading"` for both `gtk_header_bar_set_title` and `gtk_window_set_title`.

### Windows (`windows/`)

- `windows/CMakeLists.txt`:
  - Keep `set(BINARY_NAME "NWT_Reading")` (published Windows executable name).
- `windows/runner/main.cpp`:
  - Keep `window.Create(L"NWT Reading", origin, size)`.
- `windows/runner/Runner.rc`:
  - Keep `CompanyName` (`SearchWork.org`), `FileDescription` (`NWT Reading`), `InternalName` (`nwt_reading`), `LegalCopyright` (`Copyright (C) 2024 SearchWork.org. All rights reserved.`), `OriginalFilename` (`NWT Reading.exe`), and `ProductName` (`NWT Reading`).
- `windows/runner/resources/app_icon.ico`: Keep custom launcher icon.

### Web (`web/`)

- `web/index.html`:
  - Keep `<title>NWT Reading</title>`, `apple-mobile-web-app-title` (`NWT Reading`), and the meta `description`.
- `web/manifest.json`:
  - Keep `name` and `short_name` as `NWT Reading`, `background_color` and `theme_color` as `#4D70A4`, and the `description`.
- `web/favicon.png` and `web/icons/`: Keep custom launcher icons.

### Project Configuration (`pubspec.yaml` and `analysis_options.yaml`)

- `pubspec.yaml`:
  - Keep `name`, `description`, `publish_to`, `version`, dependencies, and `dev_dependencies`.
  - Update `environment.flutter` to the new `<version>` (and `environment.sdk` only when required by the upgrade).
  - Keep `flutter.uses-material-design: true`, `flutter.generate: true`, and `flutter.assets` (`assets/images/whats_new/` and `assets/repositories/`).
  - Keep the entire `msix_config` block (`msstore_appId`, `display_name`, `identity_name`, `publisher`, `publisher_display_name`, `languages`, `output_name`, `trim_logo`, `capabilities`).
- `analysis_options.yaml`:
  - Keep linter rules (`avoid_dynamic_calls: true`, `prefer_single_quotes: true`).
  - Keep strict analyzer language settings (`strict-raw-types: true`, `strict-inference: true`, `strict-casts: true`).
  - Keep `custom_lint` commented out in `analyzer.plugins`.
