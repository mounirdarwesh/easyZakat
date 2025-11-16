# easyZakat 🕌

A comprehensive cross-platform Flutter application for tracking Zakat (Islamic wealth tax) obligations on both income entries and wealth assets. Each entry/asset has its own independent hawl (354-day lunar year cycle), and Zakat (2.5%) is calculated and tracked individually.

## Features ✨

### Income Tracking
- **Multiple Income Types**: Track salary, gifts, profit, rent, investments, and other income sources
- **Individual Hawl Cycles**: Each income entry has its own 354-day zakat cycle from date received
- **Smart Status Classification**:
  - 🔴 **Due**: Hawl date has passed
  - 🟡 **Due Soon**: Within 30 days of hawl date
  - ⚪ **Not Due**: Hawl not yet complete
  - 🟢 **Paid**: Zakat has been paid
- **Interactive Filtering**: Filter entries by status with color-coded pills
- **Automatic Hawl Reset**: Hawl cycle automatically resets when zakat is paid

### Wealth Tracking
- **8 Asset Types**: Bank accounts, cash, gold, silver, stocks & investments, real estate, cryptocurrency, and other assets
- **Balance Updates**: Update current balance with automatic history recording
- **Balance History**: View complete history of balance changes with percentage calculations
- **Individual Hawl Management**: Each asset has its own 354-day cycle from date acquired
- **Real-time Zakat Calculation**: Automatically recalculates zakat (2.5%) when balance updates

### Statistics & Analytics
- **Net Worth Timeline**: Interactive line chart showing total money development over time
- **Time Range Filters**: View data for last 3/6/12 months or all time
- **Monthly Snapshots**: Historical balance reconstruction from transaction logs
- **Combined Dashboard**: Unified view of all zakat obligations across income and wealth
- **Status Breakdown**: Visual pills showing counts for each status category

### General Features
- **Multi-Currency Support**: USD, SAR, EUR, GBP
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
- **Riverpod Code Generation** - Type-safe provider generation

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
4. For desktop: Install platform-specific build tools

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

3. **Run code generation** (for Riverpod providers)
   ```bash
   dart run build_runner build --delete-conflicting-outputs
   ```

4. **Run the app**
   ```bash
   # List available devices
   flutter devices

   # Run on specific device
   flutter run -d <device-id>

   # Or run on connected device
   flutter run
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

1. **Income Entries**: Hawl date = Date received + 354 days
2. **Wealth Assets**: Hawl date = Date acquired + 354 days
3. **Zakat Amount**: Current balance × 2.5%
4. **Hawl Reset**: When zakat is paid (full payment), hawl resets to current date + 354 days

## Database Schema 💾

### Tables
- **income_entries**: Income records with hawl tracking
- **income_history**: Historical income deposits for each category
- **wealth_entries**: Asset records with balance tracking
- **wealth_history**: Historical balance changes for assets
- **settings**: User preferences and configuration

### Migration
The app handles automatic database migrations. Current version: **v4**

## Development 👨‍💻

### Running Tests
```bash
flutter test

# With coverage
flutter test --coverage
```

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

## Platform-Specific Notes 📝

### Android
- Minimum SDK: 21 (Android 5.0)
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
- [ ] Partial zakat payment system with installments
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

## License 📄

This project is licensed under the MIT License - see the LICENSE file for details.

## Support 💬

For questions, issues, or feature requests, please open an issue on GitHub.

---

**Made with ❤️ for the Muslim community**
