import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'screens/login.dart';
import 'screens/HomeShell.dart';
import 'screens/ProjectDetailScreen.dart';
import 'theme/theme_controller.dart';
import 'firebase_options.dart';
import 'services/auth_service.dart';
import 'services/local_notification_service.dart';
import 'services/performance_service.dart';

// Global navigator key for navigation from background
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

// Top-level function to handle background messages
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  
  // Handle background message
  // The notification will be shown automatically by the system
  // and will appear in Firestore, so the app will pick it up when opened
  print('Background FCM message received: ${message.notification?.title}');
  
  // Extract data for potential navigation
  final String? category = message.data['category'];
  final String? projectId = message.data['projectId'];
  
  if (category == 'task' && projectId != null) {
    // Store notification data for when app opens
    // Navigation will be handled by onMessageOpenedApp or initial message
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Initialize Local Notifications
  final LocalNotificationService localNotificationService = LocalNotificationService();
  await localNotificationService.initialize();

  // Initialize FCM
  final FirebaseMessaging messaging = FirebaseMessaging.instance;

  // Request permission (iOS/Android 13+)
  final NotificationSettings settings = await messaging.requestPermission(
    alert: true,
    badge: true,
    sound: true,
    provisional: false,
  );

  if (settings.authorizationStatus == AuthorizationStatus.authorized ||
      settings.authorizationStatus == AuthorizationStatus.provisional) {
    print('User granted notification permission');
  } else {
    print('User declined or has not accepted notification permission');
  }

  // Handle foreground messages - show local notification
  FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    print('Foreground FCM message received: ${message.notification?.title}');
    
    // Show local notification for foreground messages
    localNotificationService.showNotification(message);
  });

  // Handle notification when app is opened from terminated state
  final RemoteMessage? initialMessage = await messaging.getInitialMessage();
  if (initialMessage != null) {
    _handleNotificationNavigation(initialMessage);
  }

  // Handle notification when app is opened from background state
  FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
    print('App opened from notification: ${message.notification?.title}');
    _handleNotificationNavigation(message);
  });

  // Set up background message handler
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  runApp(const MyApp());
}

/// Handle navigation when notification is tapped
void _handleNotificationNavigation(RemoteMessage message) {
  final String? category = message.data['category'];
  final String? projectId = message.data['projectId'];

  // Navigate to appropriate screen based on notification category
  if (category == 'task' && projectId != null && navigatorKey.currentContext != null) {
    Navigator.of(navigatorKey.currentContext!).push(
      MaterialPageRoute(
        builder: (_) => ProjectDetailScreen(projectId: projectId),
      ),
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.instance.modeNotifier,
      builder: (final BuildContext context, final ThemeMode mode, final Widget? _) {
        return MaterialApp(
          navigatorKey: navigatorKey,
          debugShowCheckedModeBanner: false,
          title: 'NGO App',
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
            useMaterial3: true,
          ),
          darkTheme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple, brightness: Brightness.dark),
            brightness: Brightness.dark,
            useMaterial3: true,
          ),
          themeMode: mode,
          home: StreamBuilder<User?>(
            stream: FirebaseAuth.instance.authStateChanges(),
            builder: (context, snapshot) {
              // Show loading while checking auth state
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }

              // If user is logged in, show HomeShell and start listening to dark mode
              if (snapshot.hasData && snapshot.data != null) {
                final String? uid = snapshot.data?.uid;
                if (uid != null) {
                  // Start listening to Firestore for real-time dark mode updates
                  ThemeController.instance.listenToFirestore(uid);
                }
                return const HomeShell();
              }

              // If user is not logged in, stop listening to Firestore
              if (!snapshot.hasData || snapshot.data == null) {
                ThemeController.instance.stopListening();
              }

              // If user is not logged in, show LoginScreen
              return Builder(
                builder: (BuildContext context) {
                  return LoginScreen(
                    onLogin: () {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(builder: (_) => const HomeShell()),
                      );
                    },
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}
