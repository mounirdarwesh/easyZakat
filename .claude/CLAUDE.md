# Project Instructions

- when build something run flutter analyze

# Zakat Tracker Flutter Application

## Overview
A comprehensive cross-platform Flutter application for tracking Zakat (Islamic wealth tax) obligations on both income entries and wealth assets. Each entry/asset has its own independent hawl (354-day lunar year cycle), and Zakat (2.5%) is calculated and tracked individually.

### Key Capabilities
- **Income Tracking**: Track one-time income receipts (salary, gifts, investments, etc.)
- **Wealth Tracking**: Track ongoing wealth assets (bank accounts, gold, stocks, real estate, etc.)
- **Balance History**: Record and view historical balance changes for wealth assets
- **Individual Hawl Cycles**: Each entry/asset has its own 354-day zakat cycle
- **Combined Dashboard**: Unified view of all zakat obligations across income and wealth

## Architecture

### Data Layer
- **Models** (`lib/data/models/`):
  - `income_entry.dart`: Income entry data model with status calculation
  - `wealth_entry.dart`: Wealth asset data model with balance tracking
  - `wealth_history.dart`: Historical balance changes for wealth assets
  - `settings.dart`: User preferences and settings
  - `enums.dart`: EntryType, WealthType, EntryStatus, and Currency enums

- **Database** (`lib/data/database/`):
  - `database_helper.dart`: SQLite implementation with cross-platform support
  - Database version: 2 (supports both income and wealth tracking)
  - Tables: `income_entries`, `wealth_entries`, `wealth_history`, `settings`
  - Uses `sqflite` for mobile (Android/iOS)
  - Uses `sqflite_common_ffi` for desktop (Windows/macOS/Linux)
  - Automatic migration from v1 to v2 for existing users

- **Repositories** (`lib/data/repositories/`):
  - `entries_repository.dart`: CRUD operations for income entries
  - `wealth_repository.dart`: CRUD operations for wealth assets and balance updates
  - `settings_repository.dart`: Settings persistence

### Business Logic Layer
- **Services** (`lib/services/`):
  - `zakat_calculator.dart`: Zakat calculation (2.5% rate), hawl date calculation, nisab thresholds for gold/silver
  - `status_calculator.dart`: Entry status logic (Due, Due Soon, Not Due, Paid)
  - `export_service.dart`: CSV export for both income and wealth data

### Presentation Layer
- **State Management** (`lib/providers/`):
  - Uses Riverpod for state management
  - `providers.dart`: All app providers for income, wealth, and combined summaries
  - `EntriesNotifier`: Manages income entries state and actions
  - `WealthNotifier`: Manages wealth assets state and balance updates
  - `combinedSummaryProvider`: Aggregates income and wealth zakat obligations

- **Screens** (`lib/screens/`):
  - `home_screen.dart`: Main navigation shell with bottom tabs
  - `income_screen.dart`: Income entries list with filtering and summary
  - `wealth_screen.dart`: Wealth assets list with balance update and history
  - `add_edit_entry_screen.dart`: Form for adding/editing income entries
  - `add_edit_wealth_screen.dart`: Form for adding wealth assets

- **Widgets** (`lib/widgets/`):
  - `entry_card.dart`: Displays individual income entry with actions
  - `wealth_card.dart`: Displays wealth asset with update balance action
  - `status_badge.dart`: Color-coded status indicator
  - `summary_card.dart`: Dashboard summary cards

## Key Features

### Income Tracking
1. **Individual Hawl Tracking**: Each income entry has its own 354-day cycle from date received
2. **Income Types**: Salary, Gift, Profit, Rent, Investment, Other
3. **Status Classification**:
   - Due: Hawl date has passed
   - Due Soon: Within 30 days of hawl date
   - Not Due: Hawl not yet complete
   - Paid: Zakat has been paid
4. **Filtering**: Filter entries by status across 5 tabs
5. **Entry Management**: Add, view details, mark as paid, or delete entries

### Wealth Tracking
1. **Asset Types**: Bank Account, Cash, Gold, Silver, Stocks & Investments, Real Estate, Cryptocurrency, Other
2. **Balance Updates**: Update current balance with automatic history recording
3. **Balance History**: View complete history of balance changes with percentage calculations
4. **Individual Hawl Cycles**: Each asset has its own 354-day cycle from date acquired
5. **Real-time Zakat Calculation**: Automatically recalculates zakat when balance updates
6. **Asset Management**: Add, update balance, view history, mark zakat as paid, or delete assets

### General Features
1. **Bottom Navigation**: Easy switching between Income and Wealth views
2. **CSV Export**: Separate export functionality for income entries and wealth assets
3. **Combined Dashboard**: View total zakat obligations across all income and wealth
4. **Dark Mode**: Material Design 3 with theme support
5. **Cross-Platform**: Runs on Android, iOS, Windows, macOS, Linux
6. **Offline-First**: All data stored locally in SQLite database

## Build & Run

### Prerequisites
- Flutter SDK (latest stable)
- For Android: Android Studio with emulator or physical device
- For desktop: Platform-specific build tools

### Commands
```bash
# Get dependencies
flutter pub get

# Run on connected device/emulator
flutter run

# Run on specific device
flutter run -d <device-id>

# Run on Windows
flutter run -d windows

# Run on Android
flutter run -d <android-device-id>

# Build release APK
flutter build apk --release

# Build Windows executable
flutter build windows --release

# Clean build artifacts
flutter clean
```

### Android Specific
The app requires **core library desugaring** for Android builds. This is already configured in `android/app/build.gradle.kts`:

```kotlin
compileOptions {
    sourceCompatibility = JavaVersion.VERSION_17
    targetCompatibility = JavaVersion.VERSION_17
    isCoreLibraryDesugaringEnabled = true
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4")
}
```

## Dependencies

### Core
- `flutter_riverpod: ^2.6.1` - State management
- `riverpod_annotation: ^2.6.1` - Code generation for Riverpod

### Database
- `sqflite: ^2.4.1` - SQLite for mobile
- `sqflite_common_ffi: ^2.3.4` - SQLite for desktop
- `path_provider: ^2.1.5` - File system paths

### Utilities
- `uuid: ^4.5.1` - Unique IDs
- `intl: ^0.19.0` - Date formatting and localization
- `csv: ^6.0.0` - CSV export
- `share_plus: ^10.1.3` - Share/export functionality

### Dev Dependencies
- `flutter_lints: ^5.0.0` - Linting rules
- `build_runner: ^2.4.14` - Code generation
- `riverpod_generator: ^2.6.2` - Riverpod code generation
- `riverpod_lint: ^2.6.3` - Riverpod linting

## Development Workflow

### Adding New Features
1. Create/modify data models in `lib/data/models/`
2. Update database schema in `lib/data/database/database_helper.dart`
3. Add/modify repository methods in `lib/data/repositories/`
4. Update business logic in `lib/services/`
5. Create/update providers in `lib/providers/`
6. Build UI in `lib/screens/` and `lib/widgets/`

### Code Generation
Run code generation when modifying Riverpod providers with annotations:
```bash
dart run build_runner build --delete-conflicting-outputs
```

### Testing
```bash
# Run all tests
flutter test

# Run with coverage
flutter test --coverage
```

## Database Schema

### income_entries table
- `id` (TEXT PRIMARY KEY): UUID
- `type` (TEXT): 'salary', 'gift', 'profit', 'rent', 'investment', 'other'
- `amount` (REAL): Income amount
- `currency` (TEXT): 'USD', 'SAR', 'EUR', 'GBP'
- `date_received` (TEXT): ISO 8601 date
- `hawl_date` (TEXT): Calculated hawl completion date (date_received + 354 days)
- `zakat_amount` (REAL): Calculated Zakat (2.5%)
- `notes` (TEXT): Optional notes
- `paid_at` (TEXT): Payment date (NULL if unpaid)

### wealth_entries table
- `id` (TEXT PRIMARY KEY): UUID
- `name` (TEXT NOT NULL): Asset name (e.g., "Bank of America Checking")
- `type` (TEXT): 'bankAccount', 'cash', 'gold', 'silver', 'stocks', 'realEstate', 'crypto', 'other'
- `current_balance` (REAL NOT NULL): Current asset value
- `currency` (TEXT): 'USD', 'SAR', 'EUR', 'GBP'
- `date_acquired` (TEXT NOT NULL): ISO 8601 date when asset was acquired
- `hawl_date` (TEXT NOT NULL): Calculated hawl completion date
- `zakat_amount` (REAL NOT NULL): Calculated Zakat (2.5%)
- `last_updated` (TEXT NOT NULL): Last balance update timestamp
- `paid_at` (TEXT): Payment date (NULL if unpaid)
- `notes` (TEXT): Optional notes

### wealth_history table
- `id` (TEXT PRIMARY KEY): UUID
- `wealth_entry_id` (TEXT NOT NULL): Foreign key to wealth_entries.id
- `previous_balance` (REAL NOT NULL): Balance before update
- `new_balance` (REAL NOT NULL): Balance after update
- `changed_at` (TEXT NOT NULL): ISO 8601 timestamp of change
- `notes` (TEXT): Optional notes about the change
- Foreign key constraint with CASCADE delete

### settings table
- `id` (INTEGER PRIMARY KEY CHECK (id = 1)): Single-row constraint
- `hawl_days` (INTEGER NOT NULL DEFAULT 354): Days in hawl period
- `default_currency` (TEXT NOT NULL DEFAULT 'EUR'): Default currency
- `reminder_days_before` (INTEGER NOT NULL DEFAULT 30): Days before hawl for "due soon"
- `use_hijri_calendar` (INTEGER NOT NULL DEFAULT 0): Boolean for Hijri calendar

### Database Migrations
- **Version 1**: Initial schema with income_entries and settings
- **Version 2**: Added wealth_entries and wealth_history tables (auto-migrates existing users)

## Zakat Calculation Logic

### Constants
- Hawl period: 354 days (lunar year)
- Zakat rate: 2.5% (0.025)
- Nisab threshold (Gold): 85 grams
- Nisab threshold (Silver): 595 grams

### Status Calculation
Same logic applies to both income entries and wealth assets:
```dart
if (paidAt != null) return EntryStatus.paid;
final daysUntilHawl = hawlDate.difference(now).inDays;
if (daysUntilHawl < 0) return EntryStatus.due;
if (daysUntilHawl <= 30) return EntryStatus.soon;
return EntryStatus.notDue;
```

### Hawl Date Calculation
For income entries:
```dart
hawlDate = dateReceived + 354 days
```

For wealth assets:
```dart
hawlDate = dateAcquired + 354 days
```

### Zakat Amount Calculation
```dart
zakatAmount = currentBalance * 0.025
```

### Wealth Balance History Tracking
When updating a wealth asset balance:
1. Record current balance as `previousBalance`
2. Update to new balance
3. Create history record in `wealth_history` table
4. Recalculate zakat based on new balance
5. Update `last_updated` timestamp

History record includes:
- Change amount: `newBalance - previousBalance`
- Change percentage: `(changeAmount / previousBalance) * 100`
- Timestamp and optional notes

## Platform-Specific Notes

### Windows
- Uses `sqflite_common_ffi` for database operations
- Database file stored in application documents directory
- FFI initialization happens automatically in `database_helper.dart`

### Android
- Requires core library desugaring (already configured)
- Minimum SDK: 21 (Android 5.0)
- Target SDK: 36 (Android 16)
- Supports both 32-bit and 64-bit architectures

### iOS
- Standard SQLite support through `sqflite`
- No special configuration needed

## Troubleshooting

### MissingPluginException on Desktop
If you see `MissingPluginException` on Windows/macOS/Linux, ensure `sqflite_common_ffi` is properly initialized. Check `lib/data/database/database_helper.dart` for platform detection logic.

### Android Build Fails
If Android build fails with desugaring errors, verify that `android/app/build.gradle.kts` has:
- `isCoreLibraryDesugaringEnabled = true`
- `coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4")` in dependencies

### Database Not Found
The app creates the database automatically on first run. If issues persist:
```bash
flutter clean
flutter pub get
flutter run
```

## Recent Updates (v2.0)
- [x] **Wealth Asset Tracking**: Added comprehensive wealth tracking system
- [x] **Balance History**: Track balance changes over time with percentage calculations
- [x] **Multiple Asset Types**: Support for 8 types (bank, cash, gold, silver, stocks, real estate, crypto, other)
- [x] **Bottom Navigation**: Modern navigation pattern for switching between income and wealth views
- [x] **Database Migration**: Seamless upgrade from v1 to v2 for existing users
- [x] **Separate CSV Exports**: Export income and wealth data independently
- [x] **Nisab Constants**: Added gold (85g) and silver (595g) nisab thresholds to calculator

## Future Enhancements
- [ ] Multi-currency conversion with live exchange rates
- [ ] Gold/silver price integration for automatic nisab calculation
- [ ] Reminders/notifications for upcoming Zakat due dates
- [ ] Cloud backup and sync
- [ ] Multiple language support (Arabic, English, etc.)
- [ ] Advanced reporting and analytics dashboard
- [ ] Combined summary view showing income + wealth totals
- [ ] Import from bank statements (CSV/OFX)
- [ ] Export to PDF format with detailed reports
- [ ] Hijri calendar integration
- [ ] Widget support for quick access
