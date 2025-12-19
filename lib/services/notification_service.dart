// notification_service.dart

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/notification_model.dart';
import '../models/employee_model.dart';
import 'employee_service.dart';

class NotificationService {
  // Singleton instance
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final EmployeeService _employeeService = EmployeeService();

  /// Save FCM token to Firestore
  /// Called when token is obtained or refreshed
  Future<void> _saveTokenToFirestore(String token) async {
    try {
      final User? user = _auth.currentUser;
      if (user == null) return;

      final EmployeeModel? employee = await _employeeService.getEmployeeByUid(user.uid);
      if (employee == null) return;

      // Save token to users/{employeeId}/fcmToken
      try {
        await _firestore
            .collection('users')
            .doc(employee.employeeId)
            .update({'fcmToken': token});
      } catch (e) {
        // If document doesn't exist, create it
        await _firestore
            .collection('users')
            .doc(employee.employeeId)
            .set({'fcmToken': token});
      }
    } catch (e) {
      // Silently fail - don't block app
      print('Error saving FCM token: $e');
    }
  }

  /// Initialize FCM and get token
  /// Call this when employee logs in
  /// Non-blocking - handles permission denial gracefully
  Future<String?> initializeAndSaveToken() async {
    try {
      // Request permission for iOS (non-blocking)
      NotificationSettings settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      // If permission denied, just return null - don't block app
      if (settings.authorizationStatus != AuthorizationStatus.authorized &&
          settings.authorizationStatus != AuthorizationStatus.provisional) {
        return null;
      }

      // Get FCM token (may fail if permission denied - handle gracefully)
      String? token;
      try {
        token = await _messaging.getToken();
      } catch (e) {
        // Token retrieval failed (permission denied or other error)
        return null;
      }
      
      if (token != null) {
        // Get employeeId from employees collection
        final User? user = _auth.currentUser;
        if (user == null) return null;

        final EmployeeModel? employee = await _employeeService.getEmployeeByUid(user.uid);
        if (employee == null) return null;

        // Save token to Firestore
        await _saveTokenToFirestore(token);
        return token;
      }
      return null;
    } catch (e) {
      // Error initializing FCM token - silently fail, don't block app
      return null;
    }
  }

  /// Stream notifications for a specific employee
  /// Filters by employeeId (UID) and orders by timestamp descending
  Stream<List<NotificationModel>> streamNotifications(String uid) {
    // Query without orderBy to avoid index requirement - sort in memory instead
    // This prevents hanging if Firestore index doesn't exist
    return _firestore
        .collection('notifications')
        .where('employeeId', isEqualTo: uid)
        .snapshots()
        .map((snapshot) {
      final List<NotificationModel> notifications = snapshot.docs
          .map((doc) => NotificationModel.fromFirestore(doc))
          .toList();
      // Sort by timestamp descending in memory
      notifications.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return notifications;
    }).handleError((error) {
      // Return empty list on error instead of crashing
      return <NotificationModel>[];
    });
  }

  /// Stream notifications filtered by category
  Stream<List<NotificationModel>> streamNotificationsByCategory(
    String uid,
    String category,
  ) {
    // Query without orderBy to avoid index requirement - sort in memory instead
    // This prevents hanging if Firestore index doesn't exist
    return _firestore
        .collection('notifications')
        .where('employeeId', isEqualTo: uid)
        .where('category', isEqualTo: category)
        .snapshots()
        .map((snapshot) {
      final List<NotificationModel> notifications = snapshot.docs
          .map((doc) => NotificationModel.fromFirestore(doc))
          .toList();
      // Sort by timestamp descending in memory
      notifications.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return notifications;
    }).handleError((error) {
      // Return empty list on error instead of crashing
      return <NotificationModel>[];
    });
  }

  /// Mark notification as read
  Future<void> markAsRead(String notificationId) async {
    await _firestore
        .collection('notifications')
        .doc(notificationId)
        .update({'isRead': true});
  }

  /// Mark all notifications as read for an employee
  Future<void> markAllAsRead(String uid) async {
    final batch = _firestore.batch();
    final snapshot = await _firestore
        .collection('notifications')
        .where('employeeId', isEqualTo: uid)
        .where('isRead', isEqualTo: false)
        .get();

    for (var doc in snapshot.docs) {
      batch.update(doc.reference, {'isRead': true});
    }

    await batch.commit();
  }

  /// Get unread count for an employee
  Stream<int> streamUnreadCount(String uid) {
    try {
      return _firestore
          .collection('notifications')
          .where('employeeId', isEqualTo: uid)
          .where('isRead', isEqualTo: false)
          .snapshots()
          .map((snapshot) => snapshot.docs.length)
          .handleError((error) {
        // Return 0 on error
        return 0;
      });
    } catch (e) {
      // Return 0 if query fails
      return Stream.value(0);
    }
  }

  /// Setup token refresh listener
  /// Call this after login to handle token updates
  void setupTokenRefreshListener() {
    _messaging.onTokenRefresh.listen((newToken) {
      // Update Firestore with new token
      _saveTokenToFirestore(newToken);
    });
  }
}

