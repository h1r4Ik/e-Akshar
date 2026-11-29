<div align="center">
  <img src="assets/logo_tr.png" alt="e-Akshar Logo" width="110" />
  <h1>e-Akshar</h1>
  <p><strong>Cross-platform GST Billing, Accounting Vouchers &amp; Ledger Management for Small Business Enterprises</strong></p>

  <p>
    <img src="https://img.shields.io/badge/Flutter-%3E%3D3.3.0-02569B?logo=flutter&logoColor=white" alt="Flutter" />
    <img src="https://img.shields.io/badge/Dart-%3E%3D3.3.0-0175C2?logo=dart&logoColor=white" alt="Dart" />
    <img src="https://img.shields.io/badge/Platforms-Android%20%7C%20Windows-2EA44F" alt="Platforms" />
    <img src="https://img.shields.io/badge/Backend-Firebase-FFCA28?logo=firebase&logoColor=black" alt="Firebase" />
    <img src="https://img.shields.io/badge/Version-2.5.51--preview-blue" alt="Version" />
  </p>

  <p>
    <a href="#-features">Features</a> •
    <a href="#-screenshots">Screenshots</a> •
    <a href="#-tech-stack">Tech Stack</a> •
    <a href="#-project-structure">Project Structure</a> •
    <a href="#-getting-started">Getting Started</a> •
    <a href="#-cicd--releases">CI/CD</a>
  </p>
</div>

---

**e-Akshar** is a cross-platform Flutter application built for small and medium business enterprises to manage accounting vouchers, GST-compliant invoicing, party ledgers, document scanning, and tax reporting across **Android** and **Windows Desktop**.

## ✨ Features

### 🧾 Accounting Vouchers & PDF Billing
- **Complete Voucher Suite**: Create and manage **Sales**, **Purchase**, **Receipt**, **Payment**, **Credit Note**, and **Debit Note** vouchers.
- **GST Tax Invoices**: Built-in HSN code, quantity, rate, discount, taxable amount, **SGST / CGST / IGST**, round-off, and amount-in-words calculations.
- **Multi-Page PDF Generation**: Automatically paginates long invoices (`Continued on page 2...`) with built-in PDF viewing, downloading, printing, and sharing.

### 📷 Document Scanning & Smart Import
- **Camera Document Scanner**: Scan physical bills and vouchers using **Auto capture** or **Manual** edge detection.
- **PDF & AI-Assisted Parsing**: Extract text from PDFs (`syncfusion_flutter_pdf`) and leverage Gemini / Vision API integration with multi-key rotation to import and pre-fill voucher data.

### 📚 Ledgers, Groups & Account Books
- **Tally-Style Accounting Hierarchy**: Organize parties under **Single & Multiple Groups** (e.g., *Current Assets*, *Current Liabilities*, *Sundry Debtors*, *Sundry Creditors*) and **Single & Multiple Ledgers**.
- **Comprehensive Party Profiles**: Store GSTIN, PAN/IT No., full address, city, PIN, state, bank account details, opening balance, contact, and email.
- **Account Book & Statements**: Filter by *All*, *Creditors*, or *Debtors*, sort by balance, inspect party-wise transaction history with live closing balances, and export ledger lists to PDF.

### 📊 GST Reports & Compliance
- **GSTR Reporting**: Generate **GSTR-1**, **GSTR-2B**, **GSTR-3B**, and **GSTR-9** summaries for monthly or quarterly (`Q1`–`Q4`) filing periods.
- **Excel & JSON Export**: Export formatted Excel spreadsheets and GST-portal-compatible JSON files with Indian state code mapping.

### 🖥️ Cross-Platform UX, Security & Automation
- **Multi-Business Account Switching**: Manage multiple business entities/GSTINs from a single app with isolated Firestore collections.
- **Responsive Mobile & Desktop UI**: Adaptive navigation with mobile quick actions and a desktop sidebar workspace.
- **Customizable Keyboard Shortcuts**: Configure `Ctrl`, `Alt`, and `Ctrl+Alt` shortcuts for rapid desktop data entry and navigation.
- **Biometric & Passkey App Lock**: Protect financial data with device biometrics (`local_auth`) and a custom passkey lock.
- **Light & Dark Themes**: Switch seamlessly between dark and light modes.
- **Notifications & Auto-Updates**: Real-time Firebase Cloud Messaging (FCM) alerts, desktop/local notifications, TTS announcements, and built-in **Stable** / **Preview** update channels.

---

## 📱 Screenshots

### Home, Multi-Account & Settings

| Home Dashboard | Voucher Types | Manage Accounts | Settings |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/home-dashboard.jpg" width="200" alt="Home Dashboard" /> | <img src="docs/screenshots/accounting-vouchers-modal.jpg" width="200" alt="Accounting Vouchers Modal" /> | <img src="docs/screenshots/manage-accounts.jpg" width="200" alt="Manage Accounts" /> | <img src="docs/screenshots/settings.jpg" width="200" alt="Settings" /> |

### Vouchers, PDF Preview & Document Scanner

| Sales Voucher | Multi-Page PDF Preview | Purchase Voucher | Document Scanner |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/sales-voucher.jpg" width="200" alt="Sales Voucher" /> | <img src="docs/screenshots/voucher-pdf-preview.jpg" width="200" alt="Voucher PDF Preview" /> | <img src="docs/screenshots/purchase-voucher.jpg" width="200" alt="Purchase Voucher" /> | <img src="docs/screenshots/document-scanner.jpg" width="200" alt="Document Scanner" /> |

| Receipt Voucher | Payment Voucher | Transactions History | Account Book |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/receipt-voucher.jpg" width="200" alt="Receipt Voucher" /> | <img src="docs/screenshots/payment-voucher.jpg" width="200" alt="Payment Voucher" /> | <img src="docs/screenshots/transactions-history.jpg" width="200" alt="Transactions History" /> | <img src="docs/screenshots/account-book.jpg" width="200" alt="Account Book" /> |

### Ledgers, Groups & Party Statements

| Party Ledger Statement | Single Groups | Single Ledgers | Ledger Details |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/party-ledger-statement.jpg" width="200" alt="Party Ledger Statement" /> | <img src="docs/screenshots/single-groups.jpg" width="200" alt="Single Groups" /> | <img src="docs/screenshots/single-ledgers.jpg" width="200" alt="Single Ledgers" /> | <img src="docs/screenshots/ledger-details.jpg" width="200" alt="Ledger Details" /> |

---

## 🛠️ Tech Stack

| Layer | Technologies |
| :--- | :--- |
| **Framework** | Flutter (`>=3.3.0`), Dart (`>=3.3.0 <4.0.0`) |
| **State Management** | `provider` |
| **Backend & Cloud** | Firebase (`firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_storage`, `firebase_messaging`, Cloud Functions) |
| **PDF & Documents** | `pdf`, `printing`, `syncfusion_flutter_pdf`, `syncfusion_flutter_pdfviewer`, `flutter_pdfview`, `cunning_document_scanner`, `flutter_doc_scanner`, `excel` |
| **Networking & Env** | `dio`, `http`, `flutter_dotenv`, `connectivity_plus` |
| **Security & Auth** | `local_auth`, `local_auth_android`, `local_auth_darwin`, `shared_preferences` |
| **Notifications & Audio** | `flutter_local_notifications`, `local_notifier`, `flutter_tts` |
| **UI & Icons** | `google_fonts`, `iconsax`, `hugeicons`, `font_awesome_flutter`, `dropdown_search`, `loading_animation_widget` |

---

## 📁 Project Structure

```text
e-Akshar/
├── .github/workflows/          # GitHub Actions CI/CD (Android APK & Windows Installer releases)
├── assets/                     # App logos, bill templates, icons, and illustrations
├── docs/screenshots/           # Application screenshots for documentation
├── functions/                  # Firebase Cloud Functions (FCM push notification outbox)
├── lib/
│   ├── main.dart               # App entry point, env loading, Firebase & notification init
│   ├── firebase_options.dart   # Generated Firebase platform options
│   ├── models/                 # Data models (ledger_info.dart, voucher_data.dart)
│   ├── pages/                  # Mobile & desktop screens
│   │   ├── home.dart           # Main home dashboard
│   │   ├── manage_accounts.dart# Multi-account switcher & creation
│   │   ├── add_sales.dart      # Sales invoice & AI/PDF import
│   │   ├── add_purchase.dart   # Purchase voucher entry
│   │   ├── add_receipts.dart   # Receipt voucher entry
│   │   ├── add_payment.dart    # Payment voucher entry
│   │   ├── add_credit_note.dart# Credit note voucher entry
│   │   ├── add_debit_note.dart # Debit note voucher entry
│   │   ├── add_voucher.dart    # Unified voucher creation flow
│   │   ├── vouchers.dart       # Voucher listing & management
│   │   ├── voucher_desktop.dart# Desktop voucher workspace
│   │   ├── vouchers_types.dart # Voucher types configuration
│   │   ├── scan_and_upload_pdf.dart # Camera document scanner to PDF
│   │   ├── pdfview_screen.dart # Multi-page voucher PDF viewer
│   │   ├── accountbook.dart    # Account book (All / Creditors / Debtors)
│   │   ├── accountledger.dart  # Party ledger transactions & closing balance
│   │   ├── ledger_desktop.dart # Desktop ledger view
│   │   ├── single_group.dart   # Single accounting group management
│   │   ├── multiple_group.dart # Bulk group creation
│   │   ├── single_ledger.dart  # Single party ledger details & editing
│   │   ├── multiple_ledger.dart# Bulk ledger creation
│   │   ├── txns.dart           # Filterable transactions history
│   │   ├── gstr_reports.dart   # GSTR-1 / 2B / 3B / 9 reporting & export
│   │   ├── shortcuts_screen.dart # Customizable keyboard shortcuts
│   │   ├── settings.dart       # Theme, biometrics, passkey, and update channel
│   │   ├── passkey_lock.dart   # App passkey lock screen
│   │   ├── notification.dart   # In-app notification center
│   │   ├── profile.dart        # Business profile management
│   │   └── login.dart          # Authentication screen
│   ├── providers/              # ChangeNotifiers (account, nav, shortcut, theme)
│   ├── services/               # Core services (GSTR JSON/Excel, PDF parser, updates, notifications, biometrics)
│   ├── utils/                  # PDF generators (invoices, receipts, debit/credit notes, ledger lists) & responsive helpers
│   ├── widget/                 # Reusable UI components, desktop/mobile shells, sidebar, snackbars
│   └── widgets/                # Additional modal sheets
├── firestore.rules             # Firestore security rules
├── storage.rules               # Firebase Storage security rules
├── firebase.json               # Firebase project & rules configuration
├── installer.iss               # Inno Setup script for Windows installer
└── pubspec.yaml                # Flutter dependencies & asset configuration
```

---

## 🚀 Getting Started

### Prerequisites

- **Flutter SDK** (`>=3.3.0`) & **Dart SDK** (`>=3.3.0`) — [Install Flutter](https://docs.flutter.dev/get-started/install)
- **Android Studio** / **VS Code** with Flutter & Dart plugins
- **Firebase CLI** (`npm install -g firebase-tools`) for Firebase rules & Cloud Functions
- *(Optional, for Windows builds)* **Visual Studio** with C++ Desktop Development workload and **Inno Setup** (`iscc`)

Verify your environment:

```bash
flutter doctor
```

### 1. Clone & Install Dependencies

```bash
git clone https://github.com/hardikm1410/e-Akshar.git
cd e-Akshar
flutter pub get
```

### 2. Configure Environment Variables (`.env`)

Create a `.env` file in the project root (bundled as a Flutter asset in `pubspec.yaml`, excluded from git):

```env
GEMINI_API_KEY_1=your_gemini_api_key
GEMINI_API_KEY_2=
GEMINI_API_KEY_3=
GEMINI_API_KEY_4=
GEMINI_API_KEY_5=
GEMINI_API_KEY_6=
VISION_API_KEY_1=your_vision_api_key
UPDATE_API=your_update_endpoint_url
```

> [!NOTE]
> At least one Gemini or Vision API key is required for AI-powered bill/PDF data extraction. Multiple Gemini keys are rotated automatically if a quota limit is reached.

### 3. Firebase Setup

1. Create or select a project in the [Firebase Console](https://console.firebase.google.com/).
2. Enable **Authentication**, **Cloud Firestore**, **Firebase Storage**, and **Cloud Messaging**.
3. Configure platform credentials:
   - **Android**: Place `google-services.json` in `android/app/google-services.json`.
   - **Dart / Multi-platform**: Run `flutterfire configure` to regenerate `lib/firebase_options.dart` for your project.
4. Deploy Firestore and Storage security rules (`firestore.rules` and `storage.rules`):

```bash
firebase deploy --only firestore:rules,storage
```

> [!IMPORTANT]
> The default `firestore.rules` and `storage.rules` allow read/write access to any authenticated user (`request.auth != null`) without per-account isolation. Before sharing one Firebase project across independent businesses, add an account-membership model and enforce per-account authorization in both security rules and Cloud Functions.

### 4. Deploy Cloud Functions *(Optional, for Push Notifications)*

```bash
cd functions
npm install
firebase deploy --only functions
```

---

## 🏃 Running & Building

### Run in Development

```bash
# Run on connected Android device or emulator
flutter run

# Run on Windows desktop
flutter run -d windows
```

### Build for Production

#### Android APK & App Bundle

```bash
# Split APKs per ABI (arm64-v8a, armeabi-v7a, x86_64)
flutter build apk --split-per-abi --release

# Universal release APK
flutter build apk --release

# Play Store App Bundle
flutter build appbundle --release
```

#### Windows Executable & Installer

```bash
flutter config --enable-windows-desktop
flutter build windows --release

# Compile Windows setup wizard using Inno Setup (requires vc_redist.x64.exe in root)
iscc /DMyAppVersion="2.5.51-preview" installer.iss
```

---

## 🔄 CI/CD & Releases

The repository includes a GitHub Actions workflow at [`.github/workflows/windows-build.yml`](.github/workflows/windows-build.yml) that automatically builds and attaches both the **Android APK** (`arm64-v8a`) and **Windows Installer** (`.exe`) directly to a GitHub Release whenever changes are pushed to `master` (or triggered manually via `workflow_dispatch`).

Versions containing `-preview` in `pubspec.yaml` are automatically tagged as GitHub prereleases.

### Required GitHub Repository Secrets

| Secret | Purpose |
| :--- | :--- |
| `GEMINI_API_KEY_1` .. `GEMINI_API_KEY_6` | Gemini API keys for invoice/PDF parsing (at least one required) |
| `VISION_API_KEY_1` | Fallback Vision API key for document scanning |
| `UPDATE_API` | Endpoint URL used by the in-app updater |
| `ANDROID_KEYSTORE_BASE64` | Base64-encoded `.jks` upload keystore for Android release signing |
| `ANDROID_KEYSTORE_PASSWORD` | Android keystore password |
| `ANDROID_KEY_ALIAS` | Android signing key alias |
| `ANDROID_KEY_PASSWORD` | Android signing key password |

---

## 🐛 Troubleshooting

- **Build or dependency issues**:
  ```bash
  flutter clean && flutter pub get
  flutter analyze
  ```
- **Firestore composite index errors**: When querying bills/vouchers filtered by party and sorted by date, follow the direct index-creation link logged in the debug console inside Firebase Console.
- **Missing `.env` on startup**: Ensure `.env` exists in the project root before running `flutter run` or `flutter build`, as it is declared under `flutter.assets` in `pubspec.yaml`.
- **Android launcher icons**: Regenerate launcher icons after updating `assets/icon/icon.png` via:
  ```bash
  dart run flutter_launcher_icons
  ```

---

## 📄 License

This project is proprietary software. All rights reserved.
