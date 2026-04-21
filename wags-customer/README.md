# WAGs Customer App

Flutter mobile application for customers to book laundry services, track orders in real-time, and manage their laundry deliveries.

## Features

- **Authentication**: Email/Password and Google Sign-In
- **Map-Based Discovery**: Find nearby laundromats on an interactive Google Map
- **Order Booking**: Select services, set pickup and delivery locations
- **Real-Time Tracking**: Live order status updates and rider location tracking
- **Order History**: View all past orders and their details
- **Notifications**: Push notifications for order updates
- **Payments**: Multiple payment method support (Cash, M-Pesa, Card)

## Project Structure

```
lib/
  ├── config/
  │   ├── routes/       # Navigation configuration
  │   └── theme/        # App theme and colors
  ├── core/
  │   ├── constants.dart # App-wide constants and strings
  │   └── exceptions.dart # Custom exception classes
  ├── features/
  │   ├── auth/         # Authentication feature
  │   ├── map/          # Map and laundromat discovery
  │   ├── orders/       # Order management and tracking
  │   └── profile/      # User profile management
  ├── services/         # Firebase and location services
  └── main.dart
```

## Getting Started

### Prerequisites

- Flutter 3.10.0 or higher
- Dart 3.0.0 or higher
- Firebase account with project setup
- Google Maps API key

### Installation

1. **Clone the repository**
   ```bash
   cd wags-customer
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Configure Firebase**
   - Copy your Firebase configuration
   - Place it in the appropriate Android/iOS configuration files
   - Run: `flutterfire configure`

4. **Set environment variables**
   ```bash
   cp .env.example .env
   # Edit .env with your Firebase and Google Maps API keys
   ```

5. **Run the app**
   ```bash
   flutter run
   ```

## Firebase Setup

### Collections Required

- **users**: Customer profiles and authentication data
- **laundromats**: Laundromat information with locations
- **orders**: Order records with status tracking
- **services**: Available laundry services
- **riders**: Rider information and availability

### Security Rules

Firestore rules should enforce:
- Users can only read/write their own data
- Customers can create orders
- Riders can update order status
- Laundromat managers control their laundromat data

## Key Dependencies

- **firebase_core, firebase_auth, cloud_firestore**: Firebase integration
- **flutter_riverpod**: State management
- **google_maps_flutter**: Map integration
- **geolocator**: Location services
- **go_router**: Navigation
- **freezed**: Code generation for models

## Architecture

Uses Clean Architecture with feature-based folder structure:

- **Presentation Layer**: Pages and Widgets
- **Data Layer**: Models, Providers, and Firebase Integration
- **Domain Layer**: Business logic and entities

## Location Permissions

The app requires the following permissions:

### Android
```xml
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
```

### iOS
Add to `Info.plist`:
```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>We need your location to find nearby laundromats</string>
```

## Running Tests

```bash
flutter test
```

## Build

### Android
```bash
flutter build apk
# or for app bundle
flutter build appbundle
```

### iOS
```bash
flutter build ios
```

## Troubleshooting

### Firebase Connection Issues
- Ensure Firebase project is properly configured
- Check API keys in `.env` file
- Verify Firestore security rules allow read/write

### Location Permission Denied
- Grant location permission in app settings
- For iOS, ensure Info.plist has proper permission strings

### Google Maps Not Showing
- Verify Google Maps API key is valid
- Check API is enabled in Google Cloud Console
- Ensure key restrictions are properly set

## Contributing

Follow Flutter best practices and the established architecture pattern.

## License

Proprietary - WAGs 2026
