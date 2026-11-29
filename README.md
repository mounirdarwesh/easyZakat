# easyZakat 🕌

A cross-platform Flutter application for tracking Zakat (Islamic wealth tax) obligations on both income and wealth assets. Each income month and each asset has its own independent hawl (354-day lunar year cycle), and Zakat (2.5%) is calculated and tracked individually.

## Features ✨

### Income Tracking
- **Monthly Categories**: Income is collected in 12 month categories (January to December). Each deposit adds to the month's balance and is kept in its deposit history
- **Multiple Income Types**: Mark each deposit as salary, gift, profit, rent, investment, or other
- **Individual Hawl Cycles**: Each month has its own 354-day zakat cycle, starting with its first deposit
- **Smart Status Classification**:
  - 🔴 **Due**: The hawl date has been reached and its zakat is not paid
  - 🟠 **Partially Paid**: Part of the zakat for a passed hawl has been paid
  - 🟡 **Due Soon**: Within the reminder window before the hawl date (30 days by default, adjustable in settings)
  - ⚪ **Not Due**: Hawl not yet complete
  - 🟢 **Paid**: Zakat for the last hawl has been paid and the next one is not close yet
- **Interactive Filtering**: Filter entries by status with color-coded pills
- **Fixed Anniversary**: Each hawl falls 354 days after the previous one. Paying late does not shift it
- **Installments**: Pay zakat in full or in parts, with a payment history per month. Each passed hawl is tracked on its own, so several unpaid years add up
- **Early Payment**: Pay the coming hawl's zakat before its date
- **Transfer to Bank**: Optionally move a month's income into a bank account when its zakat is paid

### Wealth Tracking
- **8 Asset Types**: Bank accounts, cash, gold, silver, stocks & investments, real estate, cryptocurrency, and other assets
- **Balance Updates**: Update current balance with automatic history recording
- **Balance History**: View complete history of balance changes with percentage calculations
- **Individual Hawl Management**: Each asset has its own 354-day cycle from date acquired
- **Zakat Estimate**: Shows 2.5% of the current balance until the hawl date; from then on the amount owed is fixed
- **Installments and Payment History**: Same payment tracking as for income

### Statistics & Analytics
- **Net Worth Timeline**: Interactive line chart showing total money development over time
- **Time Range Filters**: View data for last 3/6/12 months or all time
- **Monthly Snapshots**: Historical balance reconstruction from transaction logs
- **Combined Dashboard**: Unified view of all zakat obligations across income and wealth
- **Status Breakdown**: Visual pills showing counts for each status category

### General Features
- **Multiple Currencies**: EUR, USD, GBP, SAR per entry (amounts are not converted between currencies)
- **Bilingual**: Full Arabic and English localization
- **CSV Export**: Separate export functionality for income entries and wealth assets
- **Dark Mode**: Material Design 3 with theme support
- **Cross-Platform**: Runs on Android, iOS, Windows, macOS, Linux
- **Offline-First**: All data stored locally in SQLite database

## Screenshots 📱

> *Screenshots coming soon*

## Technologies 🛠️

### Framework & Language
- **Flutter** - Cross-platform UI framework
- **Dart** - Programming language

### State Management
- **Riverpod 2.6.1** - Reactive state management

### Database
- **SQLite** - Local database via `sqflite` (mobile) and `sqflite_common_ffi` (desktop)
- **Path Provider** - File system access

### UI & Visualization
- **Material Design 3** - Modern UI components
- **fl_chart 0.68.0** - Interactive charts and graphs
- **Intl** - Date formatting and localization

### Utilities
- **UUID** - Unique identifiers
- **CSV** - Data export
- **Share Plus** - File sharing

## Installation 📥

### Prerequisites
1. Install [Flutter SDK](https://docs.flutter.dev/get-started/install) (latest stable)
2. For Android: Install Android Studio with SDK tools
3. For iOS: Install Xcode (macOS only)
4. For Windows: Install Visual Studio with the "Desktop development with C++" workload
5. For Linux: Install the Flutter Linux build tools and `libsqlite3-dev`

### Setup

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd easyZakat
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Run the app**
   ```bash
   # List available devices
   flutter devices

   # Run on specific device
   flutter run -d <device-id>

   # Or run on connected device
   flutter run

   # Run as a Windows desktop app
   flutter run -d windows
   ```

## Build 🏗️

### Android
```bash
# Debug APK
flutter build apk --debug

# Release APK
flutter build apk --release

# App Bundle (for Play Store)
flutter build appbundle --release
```

### iOS
```bash
flutter build ios --release
```

### Windows
```bash
flutter build windows --release
```

### macOS
```bash
flutter build macos --release
```

### Linux
```bash
flutter build linux --release
```

## Project Structure 📁

```
lib/
├── data/
│   ├── models/              # Data models (IncomeEntry, WealthEntry, etc.)
│   ├── database/            # SQLite database helper
│   └── repositories/        # Data access layer
├── services/                # Business logic (Zakat calculator, export service)
├── providers/               # Riverpod state management
├── screens/                 # UI screens (Income, Wealth, Statistics)
├── widgets/                 # Reusable UI components
│   └── charts/              # Chart widgets
├── l10n/                    # Localization files (English, Arabic)
└── main.dart                # App entry point
```

## Zakat Calculation ⚖️

### Constants
- **Hawl Period**: 354 days (Islamic lunar year)
- **Zakat Rate**: 2.5% (0.025)
- **Nisab Threshold (Gold)**: 85 grams
- **Nisab Threshold (Silver)**: 595 grams

### How It Works

1. **Income Months**: Hawl date = Date of the first deposit + 354 days
2. **Wealth Assets**: Hawl date = Date acquired + 354 days
3. **Zakat Amount**: 2.5% of the balance held on the hawl date. The amount is frozen on that day: deposits and balance changes afterwards count for the next hawl. Before the hawl date the app shows an estimate based on the current balance
4. **Next Hawl**: The next hawl date = previous hawl date + 354 days. The anniversary stays fixed even when the payment is late
5. **Due Date**: Zakat is due from the hawl date itself
6. **Payments**: A payment goes to the oldest unpaid hawl first. Paying more than is owed is refused

The hawl length and the "due soon" window can be changed in settings. Nisab is not checked yet: zakat is calculated on every balance.

## Database Schema 💾

### Tables
- **income_entries**: Monthly income categories with hawl tracking
- **income_history**: Historical income deposits for each category
- **wealth_entries**: Asset records with balance tracking
- **wealth_history**: Historical balance changes for assets
- **zakat_cycles**: Zakat owed for each hawl of an income month or asset
- **zakat_payments**: Payments made towards a zakat cycle
- **settings**: User preferences and configuration

### Migration
The app handles automatic database migrations. Current version: **v7**

## Development 👨‍💻

### Running Tests
```bash
flutter test

# A single file
flutter test test/zakat_calculator_test.dart

# With coverage
flutter test --coverage
```

The tests cover the zakat calculation and status rules, zakat cycles and payments, the repositories, the net worth history, database migrations from older versions, and the payment flow in the UI. Tests that use the database run on a temporary SQLite file.

### Continuous Integration
`.github/workflows/ci.yml` runs `flutter analyze` and `flutter test` on every pull request and every push to `main`. Pushes to `main` and manual runs also build the Android APK (arm64) and the Windows app; these artifacts are kept for 5 days.

### Code Analysis
```bash
flutter analyze
```

### Clean Build
```bash
flutter clean
flutter pub get
flutter run
```

## Localization 🌍

The app supports:
- **English** (en)
- **Arabic** (ar) - RTL support included

Localization files are auto-generated from ARB files:
- `lib/l10n/app_en.arb` - English strings
- `lib/l10n/app_ar.arb` - Arabic strings

After editing the ARB files, regenerate with `flutter gen-l10n`.

## Platform-Specific Notes 📝

### Android
- Minimum SDK: 24 (Android 7.0)
- Target SDK: 36 (Android 16)
- Requires **core library desugaring** (already configured)

### Windows
- Uses `sqflite_common_ffi` for database operations
- Database stored in application documents directory

### iOS
- Standard SQLite support through `sqflite`
- No special configuration needed

## Roadmap 🗺️

Planned features:
- [ ] Multi-currency conversion with live exchange rates
- [ ] Gold/silver price integration for automatic nisab calculation
- [ ] Push notifications for upcoming zakat due dates
- [ ] Cloud backup and sync
- [ ] PDF export with detailed reports
- [ ] Import from bank statements (CSV/OFX)
- [ ] Hijri calendar integration
- [ ] Home screen widgets

## Contributing 🤝

Contributions are welcome! Please feel free to submit a Pull Request.

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m '[Tag] Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

### Commit Tags
Use these tags for commits:
- `[Feature]` - New features
- `[Fix]` - Bug fixes
- `[Refactor]` - Code refactoring
- `[Docs]` - Documentation updates
- `[Config]` - Configuration changes
- `[Localization]` - Translation updates
- `[Test]` - Tests

## License 📄

This project is licensed under the MIT License - see the LICENSE file for details.

## Support 💬

For questions, issues, or feature requests, please open an issue on GitHub.

---

**Made with ❤️ for the Muslim community**
