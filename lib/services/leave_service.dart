import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/leave_model.dart';
import '../models/employee_model.dart';
import 'employee_service.dart';

/// LeaveService - Handles leave request operations in Firestore
/// Uses /leaveRequests/{requestId} collection with employeeId included in document
class LeaveService {
  // Singleton instance
  static final LeaveService _instance = LeaveService._internal();
  factory LeaveService() => _instance;
  LeaveService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final EmployeeService _employeeService = EmployeeService();

  /// Hardcoded total leave days per year
  static const int TOTAL_LEAVE_DAYS = 20;

  /// Get total leave (hardcoded to 20)
  int getTotalLeave() {
    return TOTAL_LEAVE_DAYS;
  }

  /// Check if user is admin
  /// Returns true if user's designation contains "admin" (case-insensitive)
  Future<bool> isAdmin(String uid) async {
    try {
      final EmployeeModel? employee = await _employeeService.getEmployeeByUid(uid);
      if (employee == null) return false;
      final String? designation = employee.designation;
      if (designation == null) return false;
      return designation.toLowerCase().contains('admin');
    } catch (e) {
      print('Error checking admin status: $e');
      return false;
    }
  }

  /// Stream leave taken count (sum of totalDays from approved leaves)
  /// Returns real-time count of approved leave days for the employee
  Stream<int> streamLeaveTaken(String uid) {
    return _firestore
        .collection('leaveRequests')
        .where('employeeId', isEqualTo: uid)
        .where('status', isEqualTo: 'approved')
        .snapshots()
        .map((QuerySnapshot snapshot) {
      int totalTaken = 0;
      for (var doc in snapshot.docs) {
        try {
          final data = doc.data() as Map<String, dynamic>;
          final int days = (data['totalDays'] as num?)?.toInt() ?? 
                          (data['days'] as num?)?.toInt() ?? 0; // Support both for backward compatibility
          totalTaken += days;
        } catch (e) {
          print('Error parsing leave document ${doc.id}: $e');
        }
      }
      return totalTaken;
    }).handleError((error) {
      // Handle permission errors gracefully
      if (error.toString().contains('permission-denied')) {
        print('Permission denied: Employee may not have access to leaves. Check Firestore security rules.');
      } else {
        print('Error fetching leave taken: $error');
      }
      // Return 0 on error to prevent crashes
      return 0;
    });
  }

  /// Stream remaining leaves (20 - leaveTaken)
  /// Updates automatically when leaveTaken changes
  Stream<int> computeRemainingLeaves(String uid) {
    return streamLeaveTaken(uid).map((int leaveTaken) {
      return TOTAL_LEAVE_DAYS - leaveTaken;
    });
  }

  /// Stream leave summary (for backward compatibility with existing UI)
  /// Returns: {totalLeaves: 20, approvedLeaves: leaveTaken, balanceLeaves: remaining}
  Stream<Map<String, int>> streamLeaveSummary(String uid) {
    return streamLeaveTaken(uid).map((int leaveTaken) {
      final int remaining = TOTAL_LEAVE_DAYS - leaveTaken;
      return {
        'totalLeaves': TOTAL_LEAVE_DAYS,
        'approvedLeaves': leaveTaken,
        'balanceLeaves': remaining,
      };
    });
  }

  /// Calculate number of days between start and end date (inclusive)
  int calculateDays(DateTime startDate, DateTime endDate) {
    // Add 1 to include both start and end dates
    return endDate.difference(startDate).inDays + 1;
  }

  /// Submit a new leave request
  /// Saves to /leaveRequests/{requestId} with employeeId included in document
  /// Returns null on success, error message string on failure
  Future<String?> submitLeaveRequest({
    required String leaveType,
    required DateTime startDate,
    required DateTime endDate,
    required String reason,
    String? supportingFileUrl,
  }) async {
    try {
      final User? user = _auth.currentUser;
      if (user == null) {
        return 'User not logged in';
      }

      // Get employee name
      final DocumentSnapshot employeeDoc = await _firestore
          .collection('employees')
          .doc(user.uid)
          .get();

      if (!employeeDoc.exists) {
        return 'Employee profile not found';
      }

      final Map<String, dynamic>? employeeData = employeeDoc.data() as Map<String, dynamic>?;
      final String employeeName = employeeData?['fullName'] ?? 
                                  employeeData?['name'] ?? 
                                  'Employee';

      // Calculate number of days
      final int totalDays = calculateDays(startDate, endDate);

      // Generate leave request ID
      final String requestId = _firestore.collection('leaveRequests').doc().id;

      // Create leave request document
      final Map<String, dynamic> leaveData = {
        'leaveId': requestId,
        'employeeId': user.uid, // Include employeeId in document
        'employeeName': employeeName,
        'leaveType': leaveType,
        'startDate': Timestamp.fromDate(startDate),
        'endDate': Timestamp.fromDate(endDate),
        'reason': reason.trim(),
        'totalDays': totalDays,
        'status': 'pending',
        if (supportingFileUrl != null) 'supportingFileUrl': supportingFileUrl,
        'createdAt': FieldValue.serverTimestamp(),
      };

      // Save to /leaveRequests/{requestId}
      await _firestore
          .collection('leaveRequests')
          .doc(requestId)
          .set(leaveData);

      // Send notification to admin (non-blocking - don't fail if this errors)
      try {
      await _sendNotificationToAdmin(
        employeeName: employeeName,
        leaveType: leaveType,
          leaveRequestId: requestId,
      );
      } catch (e) {
        // Log but don't fail the leave request submission
        print('Warning: Failed to send notification: $e');
      }

      return null; // Success
    } catch (e) {
      return 'Failed to submit leave request: ${e.toString()}';
    }
  }

  /// Get employee leave requests - Returns only requests for the specified employee
  /// Uses /leaveRequests collection filtered by employeeId
  /// Query without orderBy to avoid index requirement - sort in memory instead
  Stream<List<LeaveRequestModel>> getEmployeeLeaveRequests(String employeeId) {
    // Validate employeeId
    if (employeeId.isEmpty) {
      print('LeaveService: employeeId is empty, returning empty stream');
      return Stream.value(<LeaveRequestModel>[]);
    }

    print('LeaveService: Starting stream for employeeId: $employeeId');

    try {
      return _firestore
          .collection('leaveRequests')
          .where('employeeId', isEqualTo: employeeId)
          .snapshots()
          .map((QuerySnapshot snapshot) {
        print('LeaveService: Received ${snapshot.docs.length} leave requests for employeeId: $employeeId');
        
        final List<LeaveRequestModel> leaves = snapshot.docs
            .map((DocumentSnapshot doc) {
              try {
                return LeaveRequestModel.fromFirestore(doc);
              } catch (e) {
                print('LeaveService: Error parsing leave document ${doc.id}: $e');
                return null;
              }
            })
            .where((LeaveRequestModel? leave) => leave != null)
            .cast<LeaveRequestModel>()
            .toList();
        
        // Sort manually by createdAt descending (newest first)
        leaves.sort((a, b) {
          if (a.createdAt == null && b.createdAt == null) return 0;
          if (a.createdAt == null) return 1;
          if (b.createdAt == null) return -1;
          return b.createdAt!.compareTo(a.createdAt!);
        });
        
        print('LeaveService: Successfully parsed and sorted ${leaves.length} leave requests');
        return leaves;
      }).handleError((error) {
        print('LeaveService: Error in stream: $error');
        
        // Handle permission errors gracefully
        if (error.toString().contains('permission-denied')) {
          print('LeaveService: Permission denied - Check Firestore security rules for /leaveRequests collection');
          print('LeaveService: Required rule: allow read: if request.auth != null && request.auth.uid == resource.data.employeeId;');
        } else if (error.toString().contains('index')) {
          print('LeaveService: Index error (should not happen without orderBy): $error');
        } else {
          print('LeaveService: Unknown error: $error');
        }
        
        // Return empty list on error to prevent crashes
        return <LeaveRequestModel>[];
      });
    } catch (e) {
      print('LeaveService: Exception creating stream: $e');
      return Stream.value(<LeaveRequestModel>[]);
    }
  }

  /// Get all leave requests - Returns ALL requests (for admin)
  /// Get all leave requests - Returns ALL requests (for admin)
  /// Uses /leaveRequests collection without filtering
  /// Query without orderBy to avoid index requirement - sort in memory instead
  Stream<List<LeaveRequestModel>> getAllLeaveRequests() {
    print('LeaveService: Starting stream for all leave requests (admin)');

    try {
    return _firestore
        .collection('leaveRequests')
        .snapshots()
        .map((QuerySnapshot snapshot) {
        print('LeaveService: Received ${snapshot.docs.length} total leave requests');
        
        final List<LeaveRequestModel> leaves = snapshot.docs
            .map((DocumentSnapshot doc) {
              try {
                return LeaveRequestModel.fromFirestore(doc);
              } catch (e) {
                print('LeaveService: Error parsing leave document ${doc.id}: $e');
                return null;
              }
            })
            .where((LeaveRequestModel? leave) => leave != null)
            .cast<LeaveRequestModel>()
          .toList();
        
        // Sort manually by createdAt descending (newest first)
        leaves.sort((a, b) {
          if (a.createdAt == null && b.createdAt == null) return 0;
          if (a.createdAt == null) return 1;
          if (b.createdAt == null) return -1;
          return b.createdAt!.compareTo(a.createdAt!);
        });
        
        print('LeaveService: Successfully parsed and sorted ${leaves.length} leave requests');
        return leaves;
      }).handleError((error) {
        print('LeaveService: Error in stream: $error');
        
        // Handle permission errors gracefully
        if (error.toString().contains('permission-denied')) {
          print('LeaveService: Permission denied - Admin may not have access. Check Firestore security rules.');
        } else if (error.toString().contains('index')) {
          print('LeaveService: Index error (should not happen without orderBy): $error');
        } else {
          print('LeaveService: Unknown error: $error');
        }
        
        // Return empty list on error to prevent crashes
        return <LeaveRequestModel>[];
      });
    } catch (e) {
      print('LeaveService: Exception creating stream: $e');
      return Stream.value(<LeaveRequestModel>[]);
    }
  }

  /// Stream leave history for employee (backward compatibility)
  /// Returns all leave requests for the employee ordered by createdAt descending
  Stream<List<LeaveRequestModel>> streamLeaveHistory(String uid) {
    return getEmployeeLeaveRequests(uid);
  }

  /// Get employee leaves - Real-time stream of all leave requests for an employee
  /// This is the main method for Leave History screen (backward compatibility)
  Stream<List<LeaveRequestModel>> getEmployeeLeaves(String uid) {
    return getEmployeeLeaveRequests(uid);
  }

  /// Get leave requests stream - Automatically returns appropriate stream based on user role
  /// If user is admin, returns all leave requests. Otherwise, returns only employee's requests.
  /// Fixed: Use a simpler approach that doesn't delay stream emission
  Stream<List<LeaveRequestModel>> getLeaveRequestsStream(String uid) {
    // Validate uid
    if (uid.isEmpty) {
      print('LeaveService: uid is empty, returning empty stream');
      return Stream.value(<LeaveRequestModel>[]);
  }

    // Check admin status and return appropriate stream
    // Use asyncExpand but ensure it emits immediately
    return Stream.fromFuture(isAdmin(uid)).asyncExpand((bool isUserAdmin) {
      print('LeaveService: User is admin: $isUserAdmin, returning appropriate stream');
      if (isUserAdmin) {
        return getAllLeaveRequests();
      } else {
        return getEmployeeLeaveRequests(uid);
      }
    }).handleError((error) {
      print('LeaveService: Error in getLeaveRequestsStream: $error');
      return <LeaveRequestModel>[];
    });
  }

  /// Stream leave requests by status (for filtering)
  /// Query without orderBy to avoid index requirement - sort in memory instead
  Stream<List<LeaveRequestModel>> streamLeaveRequestsByStatus(String uid, String status) {
    // Validate uid
    if (uid.isEmpty) {
      print('LeaveService: uid is empty, returning empty stream');
      return Stream.value(<LeaveRequestModel>[]);
    }

    print('LeaveService: Starting stream for employeeId: $uid, status: $status');

    try {
    return _firestore
        .collection('leaveRequests')
        .where('employeeId', isEqualTo: uid)
        .where('status', isEqualTo: status)
        .snapshots()
        .map((QuerySnapshot snapshot) {
        print('LeaveService: Received ${snapshot.docs.length} leave requests with status: $status');
        
        final List<LeaveRequestModel> leaves = snapshot.docs
            .map((DocumentSnapshot doc) {
              try {
                return LeaveRequestModel.fromFirestore(doc);
              } catch (e) {
                print('LeaveService: Error parsing leave document ${doc.id}: $e');
                return null;
              }
            })
            .where((LeaveRequestModel? leave) => leave != null)
            .cast<LeaveRequestModel>()
          .toList();
        
        // Sort manually by createdAt descending (newest first)
        leaves.sort((a, b) {
          if (a.createdAt == null && b.createdAt == null) return 0;
          if (a.createdAt == null) return 1;
          if (b.createdAt == null) return -1;
          return b.createdAt!.compareTo(a.createdAt!);
        });
        
        print('LeaveService: Successfully parsed and sorted ${leaves.length} leave requests');
        return leaves;
      }).handleError((error) {
        print('LeaveService: Error in stream: $error');
        
        // Handle permission errors gracefully
        if (error.toString().contains('permission-denied')) {
          print('LeaveService: Permission denied - Check Firestore security rules.');
        } else if (error.toString().contains('index')) {
          print('LeaveService: Index error (should not happen without orderBy): $error');
        } else {
          print('LeaveService: Unknown error: $error');
        }
        
        // Return empty list on error to prevent crashes
        return <LeaveRequestModel>[];
      });
    } catch (e) {
      print('LeaveService: Exception creating stream: $e');
      return Stream.value(<LeaveRequestModel>[]);
    }
  }

  /// Send FCM notification to admin
  /// Note: This requires a Cloud Function or backend service to send FCM
  /// For now, we'll create a placeholder that can be called from a Cloud Function
  Future<void> _sendNotificationToAdmin({
    required String employeeName,
    required String leaveType,
    required String leaveRequestId,
  }) async {
    try {
      // Option 1: Call a Cloud Function endpoint (recommended)
      // You would create a Cloud Function that sends FCM notifications
      // For now, this is a placeholder that logs the notification data
      
      // Option 2: Direct FCM from client (not recommended for production)
      // This would require storing admin FCM tokens in Firestore
      
      // For now, we'll save notification data to Firestore
      // A Cloud Function can listen to this and send the actual FCM notification
      await _firestore.collection('notifications').add({
        'type': 'leave_request',
        'title': 'New Leave Request',
        'body': '$employeeName requested $leaveType leave',
        'leaveRequestId': leaveRequestId,
        'employeeName': employeeName,
        'leaveType': leaveType,
        'createdAt': FieldValue.serverTimestamp(),
        'read': false,
      });

      // Note: To send actual FCM notifications, create a Cloud Function that:
      // 1. Listens to the 'notifications' collection
      // 2. Sends FCM notification to admin devices
      // 3. Marks notification as sent
      
      // Example Cloud Function (Node.js):
      // exports.sendLeaveNotification = functions.firestore
      //   .document('notifications/{notificationId}')
      //   .onCreate(async (snap, context) => {
      //     const data = snap.data();
      //     if (data.type === 'leave_request') {
      //       // Get admin FCM tokens from Firestore
      //       // Send FCM notification
      //       // Mark as sent
      //     }
      //   });
    } catch (e) {
      // Log error but don't fail the leave request submission
      print('Error sending notification: $e');
    }
  }
}

