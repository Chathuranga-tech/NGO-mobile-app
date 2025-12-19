import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ThemeController {
  ThemeController._();
  static final ThemeController instance = ThemeController._();

  // Default to system theme on app launch
  final ValueNotifier<ThemeMode> modeNotifier = ValueNotifier<ThemeMode>(ThemeMode.system);
  
  StreamSubscription<DocumentSnapshot>? _firestoreSubscription;
  String? _currentUid;

  /// Listen to Firestore darkMode field for real-time updates
  /// This will automatically update theme when darkMode changes in Firestore
  void listenToFirestore(String uid) {
    // Cancel previous subscription if exists
    _firestoreSubscription?.cancel();
    _currentUid = uid;

    _firestoreSubscription = FirebaseFirestore.instance
        .collection('employees')
        .doc(uid)
        .snapshots()
        .listen(
      (DocumentSnapshot doc) {
        if (doc.exists && doc.data() != null) {
          final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
          final bool? darkMode = data['darkMode'] as bool?;
          
          // Only update if darkMode field exists and is explicitly set
          if (darkMode != null) {
            final ThemeMode newMode = darkMode ? ThemeMode.dark : ThemeMode.light;
            // Only update if different to avoid unnecessary rebuilds
            if (modeNotifier.value != newMode) {
              modeNotifier.value = newMode;
            }
          } else {
            // If field doesn't exist, use system theme
            if (modeNotifier.value != ThemeMode.system) {
              modeNotifier.value = ThemeMode.system;
            }
          }
        } else {
          // Document doesn't exist, use system theme
          if (modeNotifier.value != ThemeMode.system) {
            modeNotifier.value = ThemeMode.system;
          }
        }
      },
      onError: (error) {
        // On error, keep current theme (don't change)
        // Could also default to system theme: modeNotifier.value = ThemeMode.system;
      },
    );
  }

  /// Stop listening to Firestore (call on logout)
  void stopListening() {
    _firestoreSubscription?.cancel();
    _firestoreSubscription = null;
    _currentUid = null;
    // Reset to system theme on logout
    modeNotifier.value = ThemeMode.system;
  }

  /// Set theme directly (for user toggle)
  /// This updates Firestore, and the listener will pick up the change
  Future<void> setTheme(ThemeMode theme) async {
    final String? uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      // If not logged in, just update locally
      modeNotifier.value = theme;
      return;
    }

    // Update Firestore
    final bool isDark = theme == ThemeMode.dark;
    try {
      await FirebaseFirestore.instance
          .collection('employees')
          .doc(uid)
          .update({'darkMode': isDark});
      // The listener will automatically update modeNotifier when Firestore updates
    } catch (e) {
      // If Firestore update fails, still update locally
      modeNotifier.value = theme;
    }
  }

  /// Convenience method to toggle dark mode
  Future<void> toggleDarkMode() async {
    final ThemeMode current = modeNotifier.value;
    if (current == ThemeMode.dark) {
      await setTheme(ThemeMode.light);
    } else {
      await setTheme(ThemeMode.dark);
    }
  }

  /// Dispose resources
  void dispose() {
    stopListening();
  }
}


