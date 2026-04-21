import 'dart:async';
import 'dart:ui';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:wags_rider/firebase_options.dart';

class BackgroundTrackingService {
  static const String notificationChannelId = 'rider_tracking_channel';
  static const int notificationId = 888;

  static Future<void> initialize() async {
    final service = FlutterBackgroundService();

    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      notificationChannelId,
      'Rider Live Tracking',
      description: 'Maintains GPS connection for active deliveries',
      importance: Importance.low,
    );

    final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
        FlutterLocalNotificationsPlugin();

    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    await service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onStart,
        autoStart: false,
        isForegroundMode: true,
        notificationChannelId: notificationChannelId,
        initialNotificationTitle: 'WAGs Rider Online',
        initialNotificationContent: 'Tracking active for delivery',
        foregroundServiceNotificationId: notificationId,
      ),
      iosConfiguration: IosConfiguration(
        autoStart: false,
        onForeground: onStart,
        onBackground: onIosBackground,
      ),
    );
  }

  @pragma('vm:entry-point')
  static Future<bool> onIosBackground(ServiceInstance service) async {
    return true;
  }

  @pragma('vm:entry-point')
  static void onStart(ServiceInstance service) async {
    DartPluginRegistrant.ensureInitialized();

    // Initialize Firebase in the background isolate
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }

    final db = FirebaseDatabase.instance;
    final firestore = FirebaseFirestore.instance;
    String? currentOrderId;

    service.on('setOrderId').listen((event) {
      currentOrderId = event?['orderId'];
    });

    service.on('stopService').listen((event) {
      service.stopSelf();
    });

    Timer.periodic(const Duration(seconds: 5), (timer) async {
      try {
        final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
        );

        // Update RTDB Heartbeat + Position (Real-time)
        final riderId = FirebaseFirestore.instance.app.options.projectId; // Fallback or passed ID
        // Note: Realistically we need the actual Rider UID here. 
        // In onStart, we'd ideally pass it via the 'setRiderId' event.
        
        if (currentOrderId != null) {
          await db.ref('live_tracking/$currentOrderId').update({
            'lat': position.latitude,
            'lng': position.longitude,
            'bearing': position.heading,
            'timestamp': ServerValue.timestamp,
            'speed': position.speed,
          });
        }

        // Send update to UI
        service.invoke('update', {
          "latitude": position.latitude,
          "longitude": position.longitude,
        });

      } catch (e) {
        print('Background tracking error: $e');
      }
    });
  }
}
