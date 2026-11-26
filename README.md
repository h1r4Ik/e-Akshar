# e-Akshar

A comprehensive Flutter application for efficient data management of small business enterprises. This app provides complete business management solutions including client management, billing, inventory tracking, and financial reporting.

## 🚀 Features

- **Client Management**: Add, view, and manage client information with GSTIN validation
- **Billing System**: Create professional PDF bills with automatic calculations
- **Inventory Management**: Track products, stock levels, and pricing
- **Financial Reports**: Generate comprehensive business reports
- **PDF Generation**: Automatic PDF bill generation with professional formatting
- **Firebase Integration**: Cloud storage for data persistence and file management
- **Biometric Authentication**: Secure login with fingerprint/face recognition
- **Multi-page PDF Support**: Handle large bills that span multiple pages

## 🛠️ Prerequisites

Before you begin, ensure you have the following installed:

- **Flutter SDK** (>=3.3.0): [Installation Guide](https://flutter.dev/docs/get-started/install)
- **Dart SDK** (>=3.3.0)
- **Android Studio** or **Visual Studio Code** with Flutter extensions
- **Firebase CLI** (optional, for advanced Firebase operations)
- **Git** for version control

### Verify Installation

```bash
flutter doctor
```

## 📋 Setup Instructions

### 1. Clone the Repository

```bash
git clone <repository-url>
cd e-akshar
```

### 2. Install Dependencies

```bash
flutter pub get
```

### 3. Firebase Setup

#### Create a Firebase Project

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Click "Create a project" or select existing project
3. Enable the following services:
   - **Authentication**
   - **Firestore Database**
   - **Firebase Storage**
   - **Google Analytics** (optional)

#### Android Configuration

1. Download `google-services.json` from Firebase Console
2. Place it in `android/app/google-services.json`

#### iOS Configuration (if needed)

1. Download `GoogleService-Info.plist` from Firebase Console
2. Place it in `ios/Runner/GoogleService-Info.plist`

### 4. Firebase Security Rules

Firestore and Storage rules are maintained in `firestore.rules` and
`storage.rules`, and are configured in `firebase.json`. Deploy them with:

```bash
firebase deploy --only firestore:rules,storage
```

The current rules require Firebase Authentication, but all authenticated users
can access every account and its files. The app does not yet associate users
with specific accounts, so these rules do not provide per-account isolation.
Add an account-membership model and corresponding rule checks before allowing
users from different businesses to use the same Firebase project.

Firebase Admin SDK operations in Cloud Functions bypass these client security
rules and must be authorized separately in the function code.

### 6. Environment Configuration

Create necessary directories and ensure proper permissions:

```bash
# Create assets directory if not exists
mkdir -p assets

# Ensure proper permissions for Android
chmod +x android/gradlew
```

## 🏃‍♂️ Running the Application

### Development Mode

```bash
# Run on connected device/emulator
flutter run

# Run on specific device
flutter run -d <device-id>

# Run with hot reload
flutter run --hot
```

### Build for Production

#### Android APK

```bash
# Build debug APK
flutter build apk

# Build release APK
flutter build apk --release
```

#### Android App Bundle (Recommended)

```bash
flutter build appbundle --release
```

#### iOS (if applicable)

```bash
flutter build ios --release
```

## 📱 App Architecture

### Project Structure

```
lib/
├── main.dart                 # App entry point
├── pages/                    # UI screens
│   ├── add_bills.dart       # Bill creation
│   ├── add_clients.dart     # Client management
│   ├── client.dart          # Client listing & details
│   ├── inventory.dart       # Inventory management
│   ├── login.dart           # Authentication
│   └── reports.dart         # Financial reports
├── providers/               # State management
├── services/                # Business logic
├── utils/                   # Utilities
│   └── pdf_generator.dart   # PDF generation logic
├── widget/                  # Reusable UI components
└── firebase_options.dart    # Firebase configuration
```

### Key Components

- **PDF Generator**: Handles bill creation with multi-page support
- **Client Ledger**: Tracks client transactions and balances
- **Firebase Integration**: Cloud storage and real-time database
- **Biometric Auth**: Secure authentication using device biometrics

## 🔧 Configuration

### Firebase Indexes

The app requires specific Firestore composite indexes. Create them in Firebase Console:

1. **Bills Index** (for client ledger):
   - Collection: `bills`
   - Fields: `clientGstin` (ASC), `date` (DESC)

Use this URL to create automatically:
```
https://console.firebase.google.com/v1/r/project/e-akshar/firestore/indexes?create_composite=CkZwcm9qZWN0cy9lLWFrc2hhci9kYXRhYmFzZXMvXGRIZmF1bHQpL2NvbGxlY3Rpb25Hcm91cHMvYmlsbHMvaW5kZXhIcy9fEAEaDwoLY2xpZW50R3N0aW4QARolCgRkYXRIEAlaDAplX19uYW11X18QAg
```

### App Icons

Generate app icons:

```bash
flutter pub run flutter_launcher_icons:main
```

## 🐛 Troubleshooting

### Common Issues

1. **Firebase Connection Issues**
   - Verify `google-services.json` is in the correct location
   - Check Firebase project configuration
   - Ensure internet connectivity

2. **PDF Generation Errors**
   - Check storage permissions
   - Verify PDF dependencies are installed

3. **Build Failures**
   ```bash
   flutter clean
   flutter pub get
   flutter run
   ```

4. **Firestore Index Errors**
   - Create the required composite indexes as mentioned above
   - Wait 5-15 minutes for index creation

### Debug Commands

```bash
# Check Flutter installation
flutter doctor -v

# Clean and rebuild
flutter clean && flutter pub get

# Analyze code
flutter analyze

# Run tests
flutter test
```

## 📊 Firebase Structure

### Collections

- **clients**: Client information and balances
- **bills**: Bill records with PDF URLs
- **inventory**: Product and stock data
- **users**: User authentication data

### Storage Buckets

- **bills/**: PDF bill files organized by bill number

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test thoroughly
5. Submit a pull request

## 📄 License

This project is proprietary software. All rights reserved.

## 📞 Support

For support and questions:
- Check the troubleshooting section above
- Review Firebase console for data issues
- Ensure all dependencies are properly installed

---

**Happy Coding! 🚀**
