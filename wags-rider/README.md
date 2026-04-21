# WAGs Rider App

Flutter mobile application for riders/delivery personnel to manage orders, navigate to pickup/delivery locations, track earnings, and update order status.

## Features

- **Authentication**: Email/Password login (managed by laundromat)
- **Rider Dashboard**: View available and active orders
- **Order Management**: Accept/reject orders, update status
- **GPS Navigation**: Real-time navigation to pickup and delivery locations
- **Online Status**: Toggle online/offline availability
- **Earnings Tracking**: View daily and total earnings
- **Order History**: Track completed deliveries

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
  │   ├── dashboard/    # Rider dashboard and order listing
  │   ├── orders/       # Order management
  │   ├── earnings/     # Earnings tracking
  │   └── map/          # Navigation maps
  ├── services/         # Firebase and location services
  └── main.dart
```

## Getting Started

### Prerequisites

- Flutter 3.10.0 or higher
- Dart 3.0.0 or higher
- Firebase account with project setup
- Google Maps API key
- Background location tracking enabled (Android)

### Installation

1. **Clone the repository**
   ```bash
   cd wags-rider
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Configure Firebase**
   - Use same Firebase project as customer app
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

- **users**: User profile information
- **riders**: Rider-specific data (earnings, ratings, online status)
- **orders**: Order records (populated by customers)
- **laundromats**: Laundromat information

### Rider Document Structure

```json
{
  "userId": "user_id",
  "laundromatId": "laundromat_id",
  "isOnline": true,
  "currentLatitude": -1.2345,
  "currentLongitude": 36.7890,
  "totalOrders": 150,
  "totalEarnings": 45200,
  "rating": 4.8,
  "createdAt": "timestamp",
  "lastStatusUpdate": "timestamp",
  "lastLocationUpdate": "timestamp"
}
```

## Key Dependencies

- **firebase_core, firebase_auth, cloud_firestore**: Firebase integration
- **flutter_riverpod**: State management
- **google_maps_flutter**: Map integration
- **geolocator, location**: Location services
- **go_router**: Navigation
- **url_launcher**: Open maps and phone dialing
- **fl_chart**: Charts for earnings visualization

## Architecture

Uses Clean Architecture with feature-based folder structure:

- **Presentation Layer**: Pages and Widgets
- **Data Layer**: Models, Providers, and Firebase Integration
- **Domain Layer**: Business logic and entities

## Location Permissions

### Android
```xml
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_BACKGROUND_LOCATION" />
```

### iOS
Add to `Info.plist`:
```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>We need your location for order delivery</string>
<key>NSLocationAlwaysAndWhenInUseUsageDescription</key>
<string>We need your location for order delivery and tracking</string>
```

## Background Location Tracking

For continuous location tracking while delivering:

### Android
- Enabled in manifest
- Implement WorkManager for background tasks

### iOS
- Background modes enabled in Xcode
- Location updates enabled in capabilities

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

## Order Lifecycle

1. **Pending**: Order created by customer, awaiting rider acceptance
2. **Accepted**: Rider accepted the order
3. **Picked Up**: Rider picked up laundry from customer
4. **Washing**: Laundry is being washed (handled by laundromat)
5. **Out for Delivery**: Rider is delivering laundry back to customer
6. **Completed**: Order successfully delivered

## Earnings Calculation

- Each completed order generates earnings
- Amount depends on order value and laundromat commission structure
- Tracked in real-time
- Daily totals calculated for dashboard

## Troubleshooting

### Location Services Not Working
- Ensure permissions are granted
- Check GPS is enabled on device
- Verify location service is not disabled for app

### Firebase Connection Issues
- Verify same Firebase project is used
- Check security rules allow rider access
- Ensure rider document exists in Firestore

### Background Location Updates Not Sending
- Android: Verify WorkManager is properly configured
- iOS: Check background modes are enabled
- Ensure app is not being killed by OS

## Contributing

Follow Flutter best practices and the established architecture pattern.

## License

Proprietary - WAGs 2026
