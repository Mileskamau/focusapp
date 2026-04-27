# Focus Supermarket POS

A comprehensive Point of Sale (POS) system built with Flutter for supermarket and retail store management. Features real-time billing, inventory management, order tracking, and multi-user role support.

## Features

### 🏪 Core POS Functionality
- **Quick Product Scanning** - Barcode-based product lookup
- **Flexible Payment Methods** - Cash, Card, UPI, Wallet, M-Pesa
- **Change Calculator** - Automatic change computation for cash payments
- **Receipt Generation** - Printable/shareable digital receipts
- **Cart Management** - Add, remove, and modify items before checkout
- **Discount Support** - Role-based discount limits (5% for cashiers, 25% max for managers)

### 👥 User Management
- **Role-Based Access Control** - Manager and Cashier roles
- **Quick Login** - PIN-based authentication for fast user switching
- **Session Management** - 15-minute auto-logout on inactivity
- **Biometric Authentication** - Face ID / Fingerprint login support
- **Multi-User Support** - Track orders by user and role

### 📦 Inventory Management
- **Product Catalog** - Name, barcode, price, cost, stock quantity, category
- **Stock Tracking** - Real-time inventory levels
- **Category Organization** - Dairy, Bakery, Groceries, Personal Care, Snacks, Beverages
- **Active/Inactive Products** - Toggle product availability

### 📊 Order Management
- **Order History** - Complete transaction records
- **Order Status Tracking** - Pending, Completed, Cancelled, Refunded
- **Order Details** - Itemized receipts with tax breakdown
- **Held Orders** - Save incomplete transactions for later
- **Pending Orders** - Queue for synchronization

### 💾 Data Persistence
- **Local Storage** - Hive NoSQL database for offline operation
- **Settings Management** - Configurable application preferences
- **Backup & Restore** - Export/import local data
- **Offline-First Design** - Queue sync for future backend integration

### 🏷️ Localization
- **Currency Support** - Kenyan Shilling (Ksh) by default
- **Tax Configuration** - 10% GST rate
- **Date Formatting** - Localized date/time display

## Project Structure

```
lib/
├── main.dart                          # Application entry point
├── theme/
│   └── app_theme.dart                 # Light/dark theme definitions
├── utils/
│   └── constants.dart                 # App constants & configuration
├── models/
│   ├── product.dart                   # Product entity
│   ├── cart_item.dart                 # Cart item entity
│   ├── customer.dart                  # Customer entity
│   ├── order.dart                     # Order entity
│   └── *.g.dart                       # Generated Hive adapters
├── services/
│   ├── database_service.dart          # Hive database operations
│   ├── auth_service.dart              # Authentication logic
│   ├── session_service.dart           # Session timeout management
│   └── api_service.dart               # Future backend API integration
├── screens/
│   ├── login_screen.dart              # Login page
│   ├── quick_login_screen.dart        # PIN login page
│   ├── quick_login_setup_screen.dart  # PIN setup page
│   ├── dashboard/
│   │   └── dashboard_screen.dart      # Home dashboard
│   ├── billing/
│   │   └── billing_screen.dart        # POS billing interface
│   ├── orders/
│   │   └── orders_screen.dart         # Order history & details
│   ├── payment/
│   │   └── payment_screen.dart        # Payment method selection
│   ├── receipt/
│   │   └── receipt_screen.dart        # Receipt display
│   └── more/
│       ├── more_screen.dart           # Settings & more options
│       ├── backup_screen.dart         # Data backup/restore
│       ├── printer_settings_screen.dart # Printer configuration
│       ├── quick_login_settings_screen.dart # Quick login config
│       └── user_management_screen.dart # User management (Manager)
└── widgets/
    └── custom_widgets.dart            # Reusable UI components
```

## Getting Started

### Prerequisites

- Flutter SDK 3.10.8 or higher
- Dart SDK 3.10.8 or higher
- Android Studio / VS Code (optional)
- iOS Simulator / Android Emulator or physical device

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd focus
```

2. Install dependencies:
```bash
flutter pub get
```

3. Generate Hive adapters:
```bash
flutter pub run build_runner build
```

4. Run the application:
```bash
flutter run
```

### Building for Production

```bash
# Android
flutter build apk
flutter build appbundle

# iOS
flutter build ios
```

## Usage Guide

### First Login

Default demo credentials:
- **Username**: `counter01`
- **Password**: `demo123`

1. Enter username and password on login screen
2. Optionally enable biometric authentication (Face ID/Fingerprint)
3. Optionally set up quick login PIN for faster access

### Quick Login (PIN)

After initial login:
1. Navigate to Settings → Quick Login Setup
2. Set a 6-digit PIN for your account
3. Enable biometric authentication if desired
4. On subsequent launches, use PIN or biometrics for instant access

### Billing Workflow

1. **Add Products**
   - Scan barcode or search product from catalog
   - Products auto-add to cart with quantity 1
   - Adjust quantity as needed

2. **Review Cart**
   - View all items with prices and quantities
   - Subtotal, tax (10% GST), and total auto-calculate
   - Apply discount (role-based limits apply)

3. **Select Payment Method**
   - **Cash**: Enter tendered amount, change auto-calculates
   - **Card**: Enter mock card details (demo)
   - **UPI**: Scan QR code (placeholder)
   - **Wallet**: Enter wallet transaction ID (demo)
   - **M-Pesa**: Enter phone number, simulate STK push

4. **Complete Transaction**
   - Tap **PAY NOW**
   - Receipt screen displays with order details
   - Print or share receipt
   - Cart automatically clears

### Order History

1. Tap **Orders** in bottom navigation bar
2. View all transactions with date, total, and status
3. Filter by status (Pending, Completed, Cancelled, Refunded)
4. Tap any order to see itemized details
5. Manager role can process returns from order details

### Settings & More

- **Store Profile**: Edit store information
- **Printer Configuration**: Configure receipt printers (future)
- **Offline Sync Status**: View pending synchronization
- **Backup/Restore**: Export/import local data
- **User Management**: Create/edit users (Manager only)
- **Quick Login**: Enable/disable PIN login
- **Theme Toggle**: Switch between light/dark themes (future)
- **Logout**: Sign out of current account

## API Design (Future Backend Integration)

The application is designed for future backend integration. Endpoints follow REST conventions:

```
POST   /api/auth/login          {username, password} → {token, user}
GET    /api/products           → [{product}]
POST   /api/orders              {order} → {order}
GET    /api/orders              → [{order}]
GET    /api/orders/{id}         → {order}
PUT    /api/orders/{id}/status  {status} → {order}
POST   /api/sync                {pendingData} → {acknowledged}
```

## Dependencies

### Core
- **flutter** - UI framework
- **cupertino_icons** - iOS-style icons

### State & Persistence
- **hive** - NoSQL database for local storage
- **hive_flutter** - Flutter adapter for Hive
- **flutter_secure_storage** - Secure credential storage
- **shared_preferences** - Simple key-value storage

### Networking
- **dio** - HTTP client for API calls
- **connectivity_plus** - Network connectivity status

### Utilities
- **uuid** - Unique ID generation
- **intl** - Date/time formatting and localization
- **flutter_dotenv** - Environment variable management
- **json_annotation** - JSON serialization annotations

### UI & Charts
- **fl_chart** - Chart and graph visualization

### Development
- **flutter_lints** - Code linting rules
- **build_runner** - Code generation
- **hive_generator** - Hive adapter generation
- **json_serializable** - JSON serialization code generation

### Device Features
- **local_auth** - Biometric authentication
- **path_provider** - File system paths

## Known Limitations & Future Work

### High Priority
- [ ] **Barcode Scanning** - Integrate `mobile_scanner` for camera-based scanning
- [ ] **Printing** - Implement receipt printing with `esc_pos_bluetooth` or `esc_pos_printer`
- [ ] **Offline Sync** - Implement network sync with retry/backoff logic using `dio`
- [ ] **Backend Integration** - Connect to REST API for cloud synchronization

### Medium Priority
- [ ] **Customer Profiles** - Full CRUD with photo support and purchase history
- [ ] **Reports** - Sales reports, inventory reports, export to PDF/CSV
- [ ] **Dark Mode** - Complete theme switching implementation
- [ ] **Multi-Language** - Add `intl` for internationalization (i18n)

### Low Priority
- [ ] **Push Notifications** - Order updates with `firebase_messaging`
- [ ] **Analytics** - Usage tracking with Firebase Analytics or similar
- [ ] **Inventory Alerts** - Low stock notifications
- [ ] **Supplier Management** - Track suppliers and purchase orders

## Database Schema

### Hive Boxes

#### products
- **Key**: String (product ID)
- **Type**: Product
- **Fields**: id, name, barcode, price, costPrice, stockQty, category, imageUrl, isActive

#### customers
- **Key**: String (customer ID)
- **Type**: Customer
- **Fields**: id, name, phone, email, address, totalSpent, points

#### cart
- **Key**: String (product ID)
- **Type**: CartItem
- **Fields**: productId, quantity, price

#### orders
- **Key**: String (order ID)
- **Type**: Order
- **Fields**: id, orderNumber, userId, userName, userRole, items[], subtotal, tax, total, paymentMethod, status, createdAt, synced

#### settings
- **Key**: String
- **Type**: Map
- **Usage**: Application settings and counters

## Security Considerations

- **No hardcoded secrets** - All sensitive data stored securely
- **PIN encryption** - User PINs stored in secure storage
- **Session timeout** - Automatic logout after 15 minutes of inactivity
- **Local authentication** - Biometric authentication for app access
- **No production API keys** - Placeholder values for development

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit changes (`git commit -m 'Add amazing feature'`)
4. Push to branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## License

This project is proprietary and confidential. Unauthorized copying, modification, distribution, or use is strictly prohibited.

## Support

For issues, questions, or contributions, please contact the development team.

## Acknowledgments

- Flutter framework for cross-platform development
- Hive team for efficient local database solution
- All open-source contributors whose libraries made this project possible

---

**Version**: 1.0.0  
**Last Updated**: April 2026  
**Built with**: Flutter 3.10.8