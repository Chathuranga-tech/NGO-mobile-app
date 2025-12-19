import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/employee_model.dart';

/// EmployeeService - Handles employee profile operations in Firestore
class EmployeeService {
  // Singleton instance
  static final EmployeeService _instance = EmployeeService._internal();
  factory EmployeeService() => _instance;
  EmployeeService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Static method to update employee profile
  /// 
  /// Updates Firestore document directly - no UI changes needed
  /// Works with any screen that needs to update employee data
  static Future<void> updateProfile(Map<String, dynamic> updatedData) async {
    final String? uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw Exception('User not logged in');
    }

    await FirebaseFirestore.instance
        .collection('employees')
        .doc(uid)
        .update(updatedData);
  }

  /// Generate a unique employee ID in format EMP-XXXX
  /// 
  /// Uses getCountFromServer (matching admin panel approach) or falls back to query method.
  /// This matches the JavaScript admin implementation.
  Future<String> generateEmployeeId() async {
    try {
      // Method 1: Use count (matching admin panel approach)
      final AggregateQuerySnapshot snapshot = await _firestore
          .collection('employees')
          .count()
          .get();

      final int count = snapshot.count ?? 0;
      final int nextNumber = count + 1;
      
      return 'EMP-${nextNumber.toString().padLeft(4, '0')}';
    } catch (e) {
      // Fallback: Query for last employee ID (if count doesn't work)
      try {
        final QuerySnapshot snapshot = await _firestore
            .collection('employees')
            .orderBy('employeeId', descending: true)
            .limit(1)
            .get();

        int nextNumber = 1;
        if (snapshot.docs.isNotEmpty) {
          final Map<String, dynamic>? data = snapshot.docs.first.data() as Map<String, dynamic>?;
          final String? lastEmployeeId = data?['employeeId'] as String?;
          
          if (lastEmployeeId != null && lastEmployeeId.startsWith('EMP-')) {
            final String numberPart = lastEmployeeId.substring(4);
            try {
              nextNumber = int.parse(numberPart) + 1;
            } catch (e) {
              nextNumber = 1;
            }
          }
        }

        return 'EMP-${nextNumber.toString().padLeft(4, '0')}';
      } catch (e) {
        // Ultimate fallback: use timestamp-based ID
        return 'EMP-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
      }
    }
  }

  /// Create a new employee profile in Firestore
  /// 
  /// Returns null on success, error message string on failure
  /// Supports both minimal (self-registration) and full (admin-created) profiles
  Future<String?> createEmployee({
    required String uid,
    required String employeeId,
    required String name,
    required String email,
    required String phone,
    String? address,
    String? idProof,
    String? emergencyContact,
    String? designation,
    String? employmentType,
    String? workLocation,
    String? status,
    DateTime? joinDate,
    List<String>? skills,
  }) async {
    try {
      final EmployeeModel employee = EmployeeModel(
        uid: uid,
        employeeId: employeeId,
        fullName: name,
        email: email,
        phone: phone,
        address: address,
        idProof: idProof,
        emergencyContact: emergencyContact,
        designation: designation,
        employmentType: employmentType,
        workLocation: workLocation,
        status: status ?? 'active',
        joinDate: joinDate,
        skills: skills ?? [],
        createdAt: DateTime.now(),
      );

      await _firestore
          .collection('employees')
          .doc(uid)
          .set(employee.toFirestore());

      return null; // Success
    } catch (e) {
      return 'Failed to create employee profile: ${e.toString()}';
    }
  }

  /// Fetch employee profile by UID
  /// 
  /// Returns EmployeeModel on success, null if not found
  Future<EmployeeModel?> getEmployeeByUid(String uid) async {
    try {
      final DocumentSnapshot doc = await _firestore
          .collection('employees')
          .doc(uid)
          .get();

      if (!doc.exists) {
        return null;
      }

      return EmployeeModel.fromFirestore(doc);
    } catch (e) {
      return null;
    }
  }

  /// Update employee profile
  /// 
  /// Returns null on success, error message string on failure
  /// Supports updating any employee field
  Future<String?> updateEmployee({
    required String uid,
    String? name,
    String? email,
    String? phone,
    String? address,
    String? idProof,
    String? emergencyContact,
    String? designation,
    String? employmentType,
    String? workLocation,
    String? status,
    DateTime? joinDate,
    List<String>? skills,
  }) async {
    try {
      final Map<String, dynamic> updates = <String, dynamic>{};

      if (name != null) updates['fullName'] = name.trim();
      if (email != null) updates['email'] = email.trim();
      if (phone != null) updates['phone'] = phone.trim();
      if (address != null) updates['address'] = address.trim();
      if (idProof != null) updates['idProof'] = idProof.trim();
      if (emergencyContact != null) updates['emergencyContact'] = emergencyContact.trim();
      if (designation != null) updates['designation'] = designation.trim();
      if (employmentType != null) updates['employmentType'] = employmentType.trim();
      if (workLocation != null) updates['workLocation'] = workLocation.trim();
      if (status != null) updates['status'] = status.trim();
      if (joinDate != null) updates['joinDate'] = Timestamp.fromDate(joinDate);
      if (skills != null) updates['skills'] = skills;

      if (updates.isEmpty) {
        return null; // Nothing to update
      }

      await _firestore
          .collection('employees')
          .doc(uid)
          .update(updates);

      return null; // Success
    } catch (e) {
      return 'Failed to update employee profile: ${e.toString()}';
    }
  }

  /// Stream employee profile by UID (for real-time updates)
  Stream<EmployeeModel?> streamEmployeeByUid(String uid) {
    return _firestore
        .collection('employees')
        .doc(uid)
        .snapshots()
        .map((DocumentSnapshot doc) {
      if (!doc.exists) {
        return null;
      }
      try {
        return EmployeeModel.fromFirestore(doc);
      } catch (e) {
        return null; // Return null on parsing error
      }
    }).handleError((error) => null); // Return null on error
  }
}

