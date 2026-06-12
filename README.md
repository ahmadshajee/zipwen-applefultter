# Chatizy — E2EE Chat App (iOS)

WhatsApp-like end-to-end encrypted messaging app built with Flutter.

## Quick Start on Mac (5 minutes)

### Prerequisites

```bash
# 1. Install Homebrew (if not installed)
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# 2. Install Flutter
brew install flutter

# 3. Install Xcode from Mac App Store (free)
#    → https://apps.apple.com/app/xcode/id497799835

# 4. After Xcode is installed, accept the license:
sudo xcodebuild -license accept

# 5. Install CocoaPods
brew install cocoapods
```

### Setup & Run

```bash
# Clone this repo
git clone https://github.com/ahmadshajee/zipwen-applefultter.git
cd zipwen-applefultter

# Get dependencies
flutter pub get

# Verify everything is ready
flutter doctor

# Open Xcode for one-time signing setup
open ios/Runner.xcworkspace
```

### Xcode Signing (One-Time Setup)

1. In Xcode, select **Runner** in the left sidebar
2. Click **Runner** under TARGETS
3. Go to **Signing & Capabilities** tab
4. ✅ Check **"Automatically manage signing"**
5. Click **Team** dropdown → **Add an Account** → Sign in with your Apple ID
6. Select **"Your Name (Personal Team)"**
7. Wait for Xcode to create the provisioning profile (green checkmark = success)
8. Close Xcode

### Run on iPhone

```bash
# Connect your iPhone via USB cable
# On iPhone: tap "Trust This Computer" when prompted

# Run the app
flutter run

# That's it! The app will build, install, and launch on your iPhone.
```

### First Launch on iPhone

After the app installs, you may see **"Untrusted Developer"** error:
1. Go to **Settings → General → VPN & Device Management**
2. Tap your Apple ID email under "Developer App"
3. Tap **"Trust"**
4. Go back and open the app

---

## Project Structure

```
lib/
├── main.dart                 # App entry point
├── app.dart                  # MaterialApp with auth routing
├── config/
│   └── supabase_config.dart  # Supabase URL + anon key
├── crypto/
│   ├── key_manager.dart      # X25519/Ed25519 key generation
│   ├── session_manager.dart  # X3DH session establishment
│   └── message_crypto.dart   # AES-256-GCM encrypt/decrypt
├── database/
│   ├── app_database.dart     # Drift/SQLite local DB
│   └── app_database.g.dart   # Generated Drift code
├── models/
│   └── contact_model.dart    # User/contact model
├── screens/
│   ├── auth_screen.dart      # Login/register
│   ├── chat_list_screen.dart  # Conversation list
│   ├── chat_room_screen.dart  # Message view
│   └── new_chat_screen.dart   # Start new chat
├── services/
│   ├── auth_service.dart      # Supabase auth
│   ├── contact_service.dart   # User search
│   ├── conversation_service.dart # Conversation CRUD
│   ├── device_service.dart    # Device registration + keys
│   ├── message_service.dart   # E2EE send/receive pipeline
│   └── realtime_service.dart  # Supabase Realtime subscriptions
└── widgets/
    ├── chat_input_bar.dart    # Message compose bar
    ├── conversation_tile.dart # Chat list row
    └── message_bubble.dart    # Message bubble
```

## Architecture

- **E2EE**: Messages are encrypted on-device before sending. Server stores only ciphertext.
- **X3DH**: Session establishment using X25519 key agreement
- **AES-256-GCM**: Message encryption with authenticated encryption
- **Local-only plaintext**: Readable messages exist ONLY in the local SQLite database
- **Supabase**: Auth, device registry, encrypted envelope routing, Realtime

## Common Commands

```bash
# Run on iPhone (debug)
# Make sure your device is connected
flutter run

# Run on iOS Simulator
flutter run -d "iPhone 16"

# Analyze code for errors
flutter analyze

# Rebuild Drift database code (after schema changes)
dart run build_runner build

# Clean build cache
flutter clean
flutter pub get
```

## Troubleshooting

### "No devices found"
```bash
# Make sure iPhone is connected and trusted
flutter devices
```

### "Xcode build failed"
```bash
# Clean and rebuild
flutter clean
flutter pub get
cd ios && pod install && cd ..
flutter run
```

### "CocoaPods not installed"
```bash
brew install cocoapods
cd ios && pod install && cd ..
```

### "Minimum deployment target"
The app requires iOS 14.0+. Make sure your iPhone is running iOS 14 or later.

## Limitations (Free Apple ID)

| Limitation | Details |
|-----------|---------|
| ⏰ 7-day expiry | App stops after 7 days — just run `flutter run` again |
| 📱 Your device only | Can't install on other people's phones |
| 3️⃣ 3 app limit | Free accounts can have max 3 sideloaded apps |
