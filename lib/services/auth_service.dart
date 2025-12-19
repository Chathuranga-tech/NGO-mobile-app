import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'employee_service.dart';
import 'notification_service.dart';

/// AuthService - Handles Firebase Authentication
/// 
/// Returns null on success, error message string on failure
class AuthService {
  // Singleton instance
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final EmployeeService _employeeService = EmployeeService();

  /// Get current user
  User? get currentUser => _auth.currentUser;

  /// Register a new employee with email and password
  /// 
  /// Automatically generates employee ID and saves to employees/{uid} collection
  /// Returns null on success, error message string on failure
  Future<String?> register({
    required String email,
    required String password,
    required String name,
    required String phone,
  }) async {
    try {
      // Create user account in Firebase Authentication
      final UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final User? user = userCredential.user;
      if (user == null) {
        return 'Failed to create user account';
      }

      // Generate unique employee ID
      final String employeeId = await _employeeService.generateEmployeeId();

      // Create employee profile in Firestore
      // Using 'fullName' to match admin panel structure
      final String? error = await _employeeService.createEmployee(
        uid: user.uid,
        employeeId: employeeId,
        name: name.trim(), // Will be saved as 'fullName' in Firestore
        email: email.trim(),
        phone: phone.trim(),
        status: 'active', // Default status for self-registered employees
      );

      if (error != null) {
        // If employee profile creation fails, delete the auth user
        await user.delete();
        return error;
      }

      return null; // Success
    } on FirebaseAuthException catch (e) {
      // Handle Firebase Auth errors
      switch (e.code) {
        case 'weak-password':
          return 'The password provided is too weak.';
        case 'email-already-in-use':
          return 'An account already exists for that email.';
        case 'invalid-email':
          return 'The email address is not valid.';
        default:
          return 'Registration failed: ${e.message ?? 'Unknown error'}';
      }
    } catch (e) {
      // Handle other errors
      return 'Registration failed: ${e.toString()}';
    }
  }

  /// Login with email and password
  /// 
  /// Returns null on success, error message string on failure
  /// Automatically saves FCM token after successful login
  Future<String?> login({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      // Initialize and save FCM token after successful login (non-blocking)
      // Don't await - let it run in background so app loads immediately
      final NotificationService notificationService = NotificationService();
      notificationService.initializeAndSaveToken().then((_) {
        // Setup token refresh listener after initial token is saved
        notificationService.setupTokenRefreshListener();
      }).catchError((error) {
        // Silently handle errors - don't block app
        print('Error initializing FCM token: $error');
        return null;
      });

      return null; // Success
    } on FirebaseAuthException catch (e) {
      // Handle Firebase Auth errors
      switch (e.code) {
        case 'user-not-found':
          return 'No user found for that email.';
        case 'wrong-password':
          return 'Wrong password provided.';
        case 'invalid-email':
          return 'The email address is not valid.';
        case 'user-disabled':
          return 'This user account has been disabled.';
        default:
          return 'Login failed: ${e.message ?? 'Unknown error'}';
      }
    } catch (e) {
      // Handle other errors
      return 'Login failed: ${e.toString()}';
    }
  }

  /// Logout current user
  Future<void> logout() async {
    await _auth.signOut();
  }
}

