# Auto-Update Implementation Guide for e-Akshar

This guide explains how to set up self-hosted auto-updates for your Flutter app using GitHub Releases.

## Overview

The auto-update system:
- ✅ Checks for new versions on app startup (after 2 seconds)
- ✅ Shows an update dialog manually from Settings > "Check for Updates"
- ✅ Downloads APK (Android) or EXE (Windows) to the app's documents folder
- ✅ Shows download progress
- ✅ Automatically installs the update when download completes

## Setup Steps

### Step 1: Configure GitHub Repository

1. Go to your GitHub repository for e-Akshar
2. Create a new Release:
   - Click "Releases" → "Create a new release"
   - Tag version: `v2.1.11` (match your app's current version)
   - Title: `e-Akshar 2.1.11`
   - Description: Add release notes
   - **Attach files**: Upload your APK and EXE

### Step 2: Update UpdateService Configuration

Edit [lib/services/update_service.dart](lib/services/update_service.dart):

```dart
static const String githubOwner = 'YOUR_GITHUB_USERNAME';  // e.g., 'hardik-dev'
static const String githubRepo = 'e-akshar';                // Your repo name
```

**Example:**
```dart
static const String githubOwner = 'hardik-dev';
static const String githubRepo = 'e-akshar';
```

The service will automatically fetch from: `https://api.github.com/repos/{owner}/{repo}/releases/latest`

### Step 3: Build and Release APK/EXE

#### Android APK
```bash
flutter build apk --release
# Output: build/app/outputs/flutter-app.apk
# Rename to: e-akshar-2.1.12.apk
```

#### Windows EXE
```bash
flutter build windows --release
# Output: build/windows/x64/runner/Release/e_akshar.exe
# Rename to: e-akshar-2.1.12-windows.exe
```

### Step 4: Create GitHub Release

1. Navigate to GitHub Releases
2. Create new release with tag `v2.1.12`:
   ```
   Tag: v2.1.12
   Release Title: e-Akshar 2.1.12
   Description: Bug fixes and improvements
   ```
3. Upload both files:
   - `e-akshar-2.1.12.apk`
   - `e-akshar-2.1.12-windows.exe`

4. Click "Publish release"

### Step 5: Test the Update System

**Test on Development:**

1. Update your pubspec.yaml version to `2.1.11`
2. Build and run: `flutter run`
3. Go to Settings → "Check for Updates"
4. The app should show "Your app is up to date!" (since GitHub has no newer version)

**Create a new release on GitHub:**

1. Bump version in pubspec.yaml to `2.1.12`
2. Build APK/EXE
3. Create GitHub Release `v2.1.12` with the files
4. Run your current app (v2.1.11)
5. Go to Settings → "Check for Updates"
6. Should show update dialog → "Update Now" → Downloads → Auto-installs

**Android Installation:**
- Download completes → Opens system APK installer
- User confirms the installation

**Windows Installation:**
- Download completes → Launches new EXE
- User needs to close old app manually and confirm new one

## File Structure

```
lib/
├── services/
│   └── update_service.dart        # Core update logic
├── widget/
│   └── update_dialog.dart         # Update dialog UI
├── pages/
│   └── settings.dart              # Settings with "Check for Updates" button
└── main.dart                       # Auto-check on startup + imports
```

## Key Features

### Automatic Checks
- Runs on app startup (2-second delay)
- Only checks if user is logged in
- Catches errors gracefully

### Manual Checks
- Settings → "Check for Updates" button
- Shows loading dialog while checking
- User-friendly error messages

### Version Comparison
- Compares semantic versions (e.g., 2.1.11 vs 2.1.12)
- Handles major.minor.patch correctly
- Ignores if server version is lower

### Platform Detection
- Android: Looks for `.apk` files in release assets
- Windows: Looks for `.exe` files in release assets
- Gracefully skips if asset not found

## Environment Variables / Secrets

**No secrets required!** GitHub API is public for fetching releases.

However, if you want to use **GitHub Actions** to automate builds:

Create `.github/workflows/release.yml`:

```yaml
name: Build and Release

on:
  push:
    tags:
      - 'v*'

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      - uses: subosito/flutter-action@v2
      - run: flutter pub get
      - run: flutter build apk --release
      - name: Upload APK to Release
        uses: softprops/action-gh-release@v1
        with:
          files: build/app/outputs/flutter-app.apk
```

## Troubleshooting

| Issue | Solution |
|-------|----------|
| "Update check failed" | Check GitHub repo path in update_service.dart |
| No update dialog shown | Ensure GitHub Release has tag `vX.X.X` format |
| Download fails | Check file naming matches `.apk` or `.exe` |
| App doesn't restart (Windows) | Must close app before new EXE launches |
| Biometric lock blocks update | Update check waits for app unlock, then works |

## Architecture Notes

### UpdateService
- Pure utility class, no UI
- Handles GitHub API, version comparison, downloads
- Platform-aware (Android/Windows)
- No external dependencies beyond Flutter

### UpdateDialog
- Standalone widget reusable from Settings or main.dart
- Shows download progress
- Handles installation
- Accessible from multiple places

### Integration Points
1. **main.dart**: Auto-check on startup + shows dialog
2. **settings.dart**: Manual check button + method to show dialog
3. **update_service.dart**: Core logic for all operations

## Advanced: Self-Hosted Server

If you don't want to use GitHub Releases, you can host your own version.json:

1. Create `version.json`:
```json
{
  "version": "2.1.12",
  "apk_url": "https://yourdomain.com/downloads/e-akshar-2.1.12.apk",
  "windows_url": "https://yourdomain.com/downloads/e-akshar-2.1.12.exe",
  "release_notes": "Bug fixes and improvements"
}
```

2. Modify UpdateService to fetch this instead:
```dart
static const String _versionUrl = 'https://yourdomain.com/version.json';

static Future<UpdateInfo?> checkForUpdates() async {
  final response = await http.get(Uri.parse(_versionUrl));
  final json = jsonDecode(response.body);
  // Parse and return...
}
```

## Next Steps

- [ ] Update GitHub owner/repo in update_service.dart
- [ ] Build APK and EXE
- [ ] Create GitHub Release with v2.1.12 tag
- [ ] Test update on dev devices
- [ ] Document in-app update instructions for users
- [ ] Set up GitHub Actions for automated releases
