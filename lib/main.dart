import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_background_service/flutter_background_service.dart';

// Import your new service and existing files
import 'order_alarm_service.dart'; 
import 'firebase_options.dart';
import 'login_screen.dart';

// 🔔 Notification plugin
final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

// 🔥 STEP 2: Background handler for FCM (Handles App Killed/Background)
@pragma('vm:entry-point')
Future<void> _firebaseBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  
  // Trigger repeating alarm if it's a new order
  if (message.data['type'] == "NEW_ORDER") {
    // 🔥 Signal the background service to start the alarm
    FlutterBackgroundService().invoke("startAlarm");
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // 1. Initialize Always-On Service
  await initializeService();

  // 2. Setup FCM Background Listener
  FirebaseMessaging.onBackgroundMessage(_firebaseBackgroundHandler);

  // 3. Init local notifications
  const AndroidInitializationSettings androidSettings =
      AndroidInitializationSettings('@mipmap/ic_launcher');

  const InitializationSettings initSettings =
      InitializationSettings(android: androidSettings);

  await flutterLocalNotificationsPlugin.initialize(initSettings);

  runApp(const FastEverApp());
}

// 🛡️ FOREGROUND SERVICE SETUP
Future<void> initializeService() async {
  final service = FlutterBackgroundService();

  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'foreground_service',
    'Restaurant Service',
    description: 'Keeps order listener active',
    importance: Importance.low, 
  );

  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);

  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onStart,
      autoStart: true,
      isForegroundMode: true,
      notificationChannelId: 'foreground_service',
      initialNotificationTitle: 'FASTever Restaurant Active',
      initialNotificationContent: 'Monitoring for new orders...',
      foregroundServiceNotificationId: 888,
    ),
    iosConfiguration: IosConfiguration(),
  );
}

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();
  
  // 🔥 Listen for signals from the UI or Background Handler
  service.on('stopAlarm').listen((event) {
    OrderAlarmService.stopAlarm();
  });

  service.on('startAlarm').listen((event) {
    OrderAlarmService.startAlarm();
  });

  service.on('stopService').listen((event) {
    OrderAlarmService.stopAlarm();
    service.stopSelf();
  });
}

class FastEverApp extends StatelessWidget {
  const FastEverApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'FASTever Restaurant',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF1A1E43),
        useMaterial3: true,
      ),
      home: const LoginScreenWrapper(),
    );
  }
}

class LoginScreenWrapper extends StatefulWidget {
  const LoginScreenWrapper({super.key});

  @override
  State<LoginScreenWrapper> createState() => _LoginScreenWrapperState();
}

class _LoginScreenWrapperState extends State<LoginScreenWrapper> {
  @override
  void initState() {
    super.initState();
    _initFCM();
  }

  void _initFCM() async {
    // Request permission for Android 13+
    await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // 🔥 STEP 3: FOREGROUND LISTENER
    FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
      _showNotification(message);
      
      // Trigger repeating alarm in foreground via the service bridge
      if (message.data['type'] == "NEW_ORDER") {
        FlutterBackgroundService().invoke("startAlarm");
      }
    });
  }

  Future<void> _showNotification(RemoteMessage message) async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'orders_channel',
      'Order Notifications',
      importance: Importance.max,
      priority: Priority.high,
      fullScreenIntent: true,
      playSound: true,
      sound: RawResourceAndroidNotificationSound('alarm'), // 🔥 ONLY CHANGE
    );

    const NotificationDetails details = NotificationDetails(android: androidDetails);

    await flutterLocalNotificationsPlugin.show(
      0,
      message.data['title'] ?? "New Order 🚨",
      message.data['body'] ?? "Incoming order - Open app now!",
      details,
    );
  }

  @override
  Widget build(BuildContext context) {
    return const LoginScreen();
  }
}