# Complete Build & Packaging Guide

## Windows Executable Build

### Method 1: Standard Release Build

```bash
# Clean previous builds
flutter clean

# Get dependencies
flutter pub get

# Regenerate code
flutter pub run build_runner build --delete-conflicting-outputs

# Build release
flutter build windows --release

# Executable location:
# build/windows/x64/runner/Release/personal_developer.exe
```

**Result**: Standalone executable (~300MB with dependencies)

---

### Method 2: If MSB8066 Error Occurs

This error means Windows Defender is blocking the CMake build process.

#### Fix: Add Project to Antivirus Exclusions

```powershell
# Run as Administrator
Add-MpPreference -ExclusionPath "C:\Users\$env:USERNAME\Documents\Github\personal-developer"
```

Or manually:
1. Open Windows Security
2. Virus & threat protection → Manage settings
3. Add exclusions → Add folder
4. Choose: `C:\Users\<YourUsername>\Documents\Github\personal-developer`
5. Retry build

#### Alternative Fix: Temporary Disable

```powershell
# Disable (requires admin)
Set-MpPreference -DisableRealtimeMonitoring $true

# Build
flutter build windows --release

# Re-enable
Set-MpPreference -DisableRealtimeMonitoring $false
```

---

### Method 3: MSIX Installer Package

For distribution/enterprise use:

```bash
# Install MSIX tool
flutter pub global activate msix

# Generate installer
msix create \
  --display-name="Neural Link" \
  --publisher-display-name="Personal Developer" \
  --identity-name="NeuralLinkPersonalDeveloper" \
  --build-windows=false

# Installer location:
# build/windows/x64/runner/Release/personal_developer.msix
```

**MSIX Benefits**:
- Signed package (enterprise deployment)
- Auto-updates via Microsoft Store
- System registry integration
- Automatic uninstall cleanup

---

## Executable Deployment

### Single User (Development)

```bash
# 1. Build release
flutter build windows --release

# 2. Copy to location
copy "build\windows\x64\runner\Release\personal_developer.exe" \
     "C:\Users\$env:USERNAME\AppData\Local\Programs\"

# 3. Create Start Menu shortcut
$WshShell = New-Object -ComObject WScript.Shell
$Shortcut = $WshShell.CreateShortcut(
  "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Neural Link.lnk"
)
$Shortcut.TargetPath = "C:\Users\$env:USERNAME\AppData\Local\Programs\personal_developer.exe"
$Shortcut.Save()
```

### Organization/Multiple Users

```bash
# Create portable folder for distribution
mkdir "Neural Link"
xcopy "build\windows\x64\runner\Release\" "Neural Link\" /E /I

# Users run:
# Neural Link\personal_developer.exe
```

---

## Auto-Launch Configuration

### Windows Auto-Start (In-App)

Settings → Toggle "Windows Auto-Launch"

This creates registry entry:
```
HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Run
Name: NeuralLink
Value: C:\Users\<User>\AppData\Local\Programs\personal_developer.exe
```

### Manual Registry Setup

```powershell
# Add auto-launch (run as admin)
$RegPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"
$ExePath = "C:\Users\$env:USERNAME\AppData\Local\Programs\personal_developer.exe"
New-ItemProperty -Path $RegPath -Name "NeuralLink" -Value $ExePath -Force
```

---

## iOS Build

### Prerequisites

- macOS with Xcode 13+
- Apple Developer account (for distribution)

### Build for iOS

```bash
# Development build
flutter build ios --no-codesign

# Release build (requires certificate)
flutter build ios --release \
  --codesign \
  --build-number=1

# Build output:
# build/ios/iphoneos/Runner.app
```

### Package for App Store

1. Open `ios/Runner.xcworkspace` in Xcode
2. Select Runner → Product → Scheme → Runner
3. Product → Archive
4. Organizer → Distribute App
5. Select distribution method (TestFlight/App Store)

---

## Code Signing (Enterprise Only)

### Windows Code Signing

```bash
# Install Signtool (part of Windows SDK)

# Sign executable
signtool sign /f "path\to\certificate.pfx" \
  /p "password" \
  /t "http://timestamp.server.com" \
  "build\windows\x64\runner\Release\personal_developer.exe"
```

### MSIX Signing

```bash
msix create --build-windows=false
# MSIX are auto-signed for enterprise/Store distribution
```

---

## Build Troubleshooting

### Clean Build

```bash
# Remove all build artifacts
flutter clean

# Remove generated code
rm -Force -Recurse ".dart_tool"

# Reinstall
flutter pub get
flutter pub run build_runner build --delete-conflicting-outputs
```

### Check Build Environment

```bash
# Full diagnostics
flutter doctor -v

# Check Visual Studio
flutter doctor --android --windows

# Validate CMake
cmake --version
```

### Build Logs

Build logs saved in:
- `build/windows/x64/CMakeFiles/CMakeOutput.log`
- `build/windows/x64/CMakeFiles/CMakeError.log`

Inspect for detailed errors.

---

## Size Optimization

### Reduce Executable Size

By default: **~300MB** (includes Flutter runtime + all dependencies)

### Options:

1. **Strip Debug Info** (10-15% reduction)
```bash
flutter build windows --release --split-debug-info=.
```

2. **Exclude Unused Plugins**
   - Edit `pubspec.yaml`
   - Remove unused dependencies
   - Rebuild

3. **App Bundle**
   - Use MSIX for distribution (Windows handles optimization)

---

## Version Management

### Update App Version

Edit `pubspec.yaml`:
```yaml
version: 1.0.0+1  # 1.0.0 = semantic, +1 = build number
```

Update Windows app version:
1. Edit `windows/runner/Runner.rc`
2. Change `FILEVERSION 1,0,0,1`
3. Rebuild

---

## Performance Benchmarks

| Metric | Value |
|--------|-------|
| Startup Time | ~2-3 seconds |
| Memory Usage | ~150MB idle |
| Build Time | ~2 min (clean), ~30s (incremental) |
| Executable Size | ~300MB |
| First Sync Call | 3-5 seconds (network dependent) |

---

## Distribution Checklist

- [ ] Version number updated
- [ ] README.md updated
- [ ] Code formatted (`dart format lib/`)
- [ ] No lint errors (`flutter analyze`)
- [ ] Clean build successful
- [ ] Tested on Windows 10/11
- [ ] Executable tested for crashes
- [ ] Database persistence verified
- [ ] Gemini API calls working
- [ ] auto-launch tested

---

## Next Steps

- **Development**: Use `flutter run` for hot reload during development
- **Testing**: Build release, test thoroughly on Windows 10/11
- **Distribution**: Use MSIX for enterprise, standalone .exe for personal use
- **Support**: Keep Windows defender exclusion active if building frequently

---

**Last Updated**: April 8, 2026

