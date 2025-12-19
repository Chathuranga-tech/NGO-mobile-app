import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'attendance_service.dart';

/// PerformanceService - Handles real-time performance metrics from Firestore
/// Calculates tasks completed, attendance rate, leave balance, and impact points
class PerformanceService {
  // Singleton instance
  static final PerformanceService _instance = PerformanceService._internal();
  factory PerformanceService() => _instance;
  PerformanceService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Stream of tasks completed count
  /// Uses /tasks collection with assignedEmployees arrayContains
  Stream<int> streamTasksCompleted(String employeeId) {
    if (employeeId.isEmpty) {
      return Stream.value(0);
    }
    return _firestore
        .collection('tasks')
        .where('assignedEmployees', arrayContains: employeeId)
        .where('status', isEqualTo: 'completed')
        .snapshots()
        .map((QuerySnapshot snapshot) => snapshot.docs.length)
        .handleError((error) {
          print('PerformanceService: Error in streamTasksCompleted: $error');
          return 0;
        }); // Return 0 on error
  }

  /// Stream of attendance rate (percentage)
  /// Calculates: (approved attendance / total working days) * 100
  /// Uses /attendance collection with employeeId field
  Stream<double> streamAttendanceRate(String employeeId) {
    if (employeeId.isEmpty) {
      return Stream.value(0.0);
    }
    return _firestore
        .collection('attendance')
        .where('employeeId', isEqualTo: employeeId)
        .snapshots()
        .map((QuerySnapshot snapshot) {
      // Filter approved attendance
      int approvedCount = 0;
      for (final doc in snapshot.docs) {
        final Map<String, dynamic>? data = doc.data() as Map<String, dynamic>?;
        final String status = data?['status'] as String? ?? 'pending';
        if (status == 'approved') {
          approvedCount++;
        }
      }
      
      // Calculate total working days (current month)
      final DateTime now = DateTime.now();
      final DateTime startOfMonth = DateTime(now.year, now.month, 1);
      final DateTime endOfMonth = DateTime(now.year, now.month + 1, 0);
      
      // Count working days (excluding weekends)
      int totalWorkingDays = 0;
      for (DateTime date = startOfMonth; date.isBefore(endOfMonth.add(const Duration(days: 1))); date = date.add(const Duration(days: 1))) {
        if (date.weekday != DateTime.saturday && date.weekday != DateTime.sunday) {
          totalWorkingDays++;
        }
      }
      
      if (totalWorkingDays == 0) return 0.0;
      return (approvedCount / totalWorkingDays) * 100;
    }).handleError((error) {
      print('PerformanceService: Error in streamAttendanceRate: $error');
      return 0.0;
    }); // Return 0.0 on error
  }

  /// Stream of leave balance
  /// Default: 20 days - (total approved leave days)
  /// Uses /leaveRequests collection with employeeId field
  Stream<int> streamLeaveBalance(String employeeId) {
    if (employeeId.isEmpty) {
      return Stream.value(20);
    }
    return _firestore
        .collection('leaveRequests')
        .where('employeeId', isEqualTo: employeeId)
        .where('status', isEqualTo: 'approved')
        .snapshots()
        .map((QuerySnapshot snapshot) {
      int totalLeaveDays = 0;
      for (final doc in snapshot.docs) {
        final Map<String, dynamic>? data = doc.data() as Map<String, dynamic>?;
        final int days = data?['totalDays'] as int? ?? 0;
        totalLeaveDays += days;
      }
      
      const int defaultLeaveBalance = 20;
      return defaultLeaveBalance - totalLeaveDays;
    }).handleError((error) {
      print('PerformanceService: Error in streamLeaveBalance: $error');
      return 20;
    }); // Return default on error
  }

  /// Stream of impact points from employee document
  Stream<int> streamImpactPoints(String employeeId) {
    return _firestore
        .collection('employees')
        .doc(employeeId)
        .snapshots()
        .map((DocumentSnapshot doc) {
      if (!doc.exists) return 0;
      final Map<String, dynamic>? data = doc.data() as Map<String, dynamic>?;
      return data?['impactPoints'] as int? ?? 0;
    }).handleError((error) => 0); // Return 0 on error
  }

  /// Stream of productivity percentage
  /// Calculates: (impactPoints / maxPossiblePoints) * 100
  /// maxPossiblePoints = completedTasks * 10
  /// Note: This is a simplified calculation - can be enhanced with proper stream combination
  Stream<double> streamProductivityPercentage(String employeeId) {
    // For now, return a simple calculation based on impact points
    // This can be enhanced with proper stream combination if needed
    return streamImpactPoints(employeeId).map((int impactPoints) {
      // Simplified: assume 1000 is max points for 100%
      const int maxPoints = 1000;
      if (maxPoints == 0) return 0.0;
      return (impactPoints / maxPoints) * 100;
    });
  }

  /// Stream of employee settings (darkMode, language, leaveBalance, impactPoints)
  Stream<Map<String, dynamic>> streamEmployeeSettings(String employeeId) {
    return _firestore
        .collection('employees')
        .doc(employeeId)
        .snapshots()
        .map((DocumentSnapshot doc) {
      if (!doc.exists) {
        return <String, dynamic>{
          'darkMode': false,
          'language': 'en',
          'leaveBalance': 20,
          'impactPoints': 0,
        };
      }
      
      final Map<String, dynamic>? data = doc.data() as Map<String, dynamic>?;
      return <String, dynamic>{
        'darkMode': data?['darkMode'] as bool? ?? false,
        'language': data?['language'] as String? ?? 'en',
        'leaveBalance': data?['leaveBalance'] as int? ?? 20,
        'impactPoints': data?['impactPoints'] as int? ?? 0,
      };
    }).handleError((error) => <String, dynamic>{
      'darkMode': false,
      'language': 'en',
      'leaveBalance': 20,
      'impactPoints': 0,
    }); // Return defaults on error
  }

  /// Update dark mode setting
  Future<void> updateDarkMode(String employeeId, bool darkMode) async {
    await _firestore
        .collection('employees')
        .doc(employeeId)
        .set({'darkMode': darkMode}, SetOptions(merge: true));
  }

  /// Update language setting
  Future<void> updateLanguage(String employeeId, String language) async {
    await _firestore
        .collection('employees')
        .doc(employeeId)
        .update({'language': language});
  }

  /// Get monthly attendance data for report
  /// Uses /attendance collection with employeeId field
  Future<List<Map<String, dynamic>>> getMonthlyAttendance(String employeeId, DateTime month) async {
    if (employeeId.isEmpty) {
      return <Map<String, dynamic>>[];
    }
    final DateTime startOfMonth = DateTime(month.year, month.month, 1);
    final DateTime endOfMonth = DateTime(month.year, month.month + 1, 0, 23, 59, 59);
    final String startDateStr = DateFormat('yyyy-MM-dd').format(startOfMonth);
    final String endDateStr = DateFormat('yyyy-MM-dd').format(endOfMonth);
    
    // Query attendance collection
    final QuerySnapshot snapshot = await _firestore
        .collection('attendance')
        .where('employeeId', isEqualTo: employeeId)
        .where('status', isEqualTo: 'approved')
        .get();
    
    // Filter by date range in memory (Firestore doesn't support multiple where clauses on different fields easily)
    final List<Map<String, dynamic>> filtered = <Map<String, dynamic>>[];
    for (final doc in snapshot.docs) {
      final Map<String, dynamic>? data = doc.data() as Map<String, dynamic>?;
      final String? dateStr = data?['date'] as String?;
      if (dateStr != null) {
        // Compare date strings (YYYY-MM-DD format allows string comparison)
        final int dateComparison = dateStr.compareTo(startDateStr);
        final int endComparison = dateStr.compareTo(endDateStr);
        if (dateComparison >= 0 && endComparison <= 0) {
          filtered.add({
            'date': dateStr,
            'checkIn': data?['checkIn'] as Map<String, dynamic>?,
            'checkOut': data?['checkOut'] as Map<String, dynamic>?,
          });
        }
      }
    }
    
    return filtered;
  }

  /// Get monthly leave data for report
  /// Uses /leaveRequests collection with employeeId field
  Future<List<Map<String, dynamic>>> getMonthlyLeave(String employeeId, DateTime month) async {
    if (employeeId.isEmpty) {
      return <Map<String, dynamic>>[];
    }
    final DateTime startOfMonth = DateTime(month.year, month.month, 1);
    final DateTime endOfMonth = DateTime(month.year, month.month + 1, 0, 23, 59, 59);
    
    final QuerySnapshot snapshot = await _firestore
        .collection('leaveRequests')
        .where('employeeId', isEqualTo: employeeId)
        .where('status', isEqualTo: 'approved')
        .get();

    // Filter by date range in memory
    final List<Map<String, dynamic>> filtered = <Map<String, dynamic>>[];
    for (final doc in snapshot.docs) {
      final Map<String, dynamic>? data = doc.data() as Map<String, dynamic>?;
      final Timestamp? createdAt = data?['createdAt'] as Timestamp?;
      if (createdAt != null) {
        final DateTime createdDate = createdAt.toDate();
        if (createdDate.isAfter(startOfMonth.subtract(const Duration(days: 1))) &&
            createdDate.isBefore(endOfMonth.add(const Duration(days: 1)))) {
          filtered.add({
            'type': data?['leaveType'] as String?,
            'days': data?['totalDays'] as int? ?? 0,
            'createdAt': createdAt,
          });
        }
      }
    }
    
    return filtered;
  }

  /// Get monthly tasks data for report
  /// Uses /tasks collection with assignedEmployees arrayContains
  Future<List<Map<String, dynamic>>> getMonthlyTasks(String employeeId, DateTime month) async {
    if (employeeId.isEmpty) {
      return <Map<String, dynamic>>[];
    }
    final DateTime startOfMonth = DateTime(month.year, month.month, 1);
    final DateTime endOfMonth = DateTime(month.year, month.month + 1, 0, 23, 59, 59);
    
    final QuerySnapshot snapshot = await _firestore
        .collection('tasks')
        .where('assignedEmployees', arrayContains: employeeId)
        .where('status', isEqualTo: 'completed')
        .get();

    // Filter by date range in memory
    final List<Map<String, dynamic>> filtered = <Map<String, dynamic>>[];
    for (final doc in snapshot.docs) {
      final Map<String, dynamic>? data = doc.data() as Map<String, dynamic>?;
      final Timestamp? completedAt = data?['completedAt'] as Timestamp?;
      if (completedAt != null) {
        final DateTime completedDate = completedAt.toDate();
        if (completedDate.isAfter(startOfMonth.subtract(const Duration(days: 1))) &&
            completedDate.isBefore(endOfMonth.add(const Duration(days: 1)))) {
          filtered.add({
            'title': data?['title'] as String?,
            'completedAt': completedAt,
          });
        }
      }
    }
    
    return filtered;
  }

  /// Calculate monthly impact percentage based on attendance
  /// Formula: (presentDays / totalWorkingDays) * 100
  /// Where:
  ///   - presentDays = count of approved attendanceType="present" in current month
  ///   - totalWorkingDays = weekdays (Mon-Fri) in current month
  /// Returns a stream that always emits (never null) - emits 0.0 if error
  Stream<double> calculateMonthlyImpactPercentage(String employeeId) {
    if (employeeId.isEmpty) {
      print('PerformanceService: employeeId is empty for calculateMonthlyImpactPercentage, returning 0.0');
      return Stream.value(0.0);
    }

    print('PerformanceService: Starting monthly impact percentage calculation for employeeId: $employeeId');

    // Get working days count for current month (Mon-Fri only)
    final int workingDays = getWorkingDaysThisMonth();
    print('PerformanceService: Total working days this month: $workingDays');

    if (workingDays == 0) {
      print('PerformanceService: No working days this month, returning 0.0');
      return Stream.value(0.0);
    }

    // Get present days stream from AttendanceService
    final AttendanceService attendanceService = AttendanceService();
    return attendanceService.getPresentCountThisMonth(employeeId).map((int presentDays) {
      final double impactPercentage = (presentDays / workingDays) * 100;
      print('PerformanceService: Impact percentage: $impactPercentage% (presentDays: $presentDays, workingDays: $workingDays)');
      return impactPercentage;
    }).handleError((error) {
      print('PerformanceService: ERROR in calculateMonthlyImpactPercentage: $error');
      return 0.0;
    });
  }

  /// Get count of working days (Mon-Fri) in current month
  /// Returns the number of weekdays (excluding weekends)
  int getWorkingDaysThisMonth() {
    final DateTime now = DateTime.now();
    final DateTime startOfMonth = DateTime(now.year, now.month, 1);
    final DateTime endOfMonth = DateTime(now.year, now.month + 1, 0);
    
    int workingDays = 0;
    for (DateTime date = startOfMonth; 
         date.isBefore(endOfMonth.add(const Duration(days: 1))); 
         date = date.add(const Duration(days: 1))) {
      // Count only weekdays (Monday = 1, Friday = 5)
      if (date.weekday >= DateTime.monday && date.weekday <= DateTime.friday) {
        workingDays++;
      }
    }
    
    return workingDays;
  }

  /// Stream of attendance percentage for current month
  /// Calculates: (approved attendance / total working days) * 100
  /// Returns a stream that always emits (never null) - emits 0.0 if error
  Stream<double> streamAttendancePercentage(String employeeId) {
    if (employeeId.isEmpty) {
      return Stream.value(0.0);
    }

    // Get working days count for current month
    final int workingDays = getWorkingDaysThisMonth();
    
    if (workingDays == 0) {
      return Stream.value(0.0);
    }

    // Get approved attendance count for current month
    final AttendanceService attendanceService = AttendanceService();
    return attendanceService.getApprovedAttendanceStream(employeeId).map((List<Map<String, dynamic>> records) {
      // Filter records for current month
      final DateTime now = DateTime.now();
      final DateTime startOfMonth = DateTime(now.year, now.month, 1);
      final String startDate = DateFormat('yyyy-MM-dd').format(startOfMonth);
      
      int approvedCount = 0;
      for (final record in records) {
        final String? dateStr = record['date'] as String?;
        if (dateStr != null && dateStr.compareTo(startDate) >= 0) {
          approvedCount++;
        }
      }
      
      final double percentage = (approvedCount / workingDays) * 100;
      print('PerformanceService: Attendance percentage: $percentage% (approved: $approvedCount, workingDays: $workingDays)');
      return percentage;
    }).handleError((error) {
      print('PerformanceService: ERROR in streamAttendancePercentage: $error');
      return 0.0;
    });
  }

  /// Get all performance metrics for a month (for PDF report)
  Future<Map<String, dynamic>> getMonthlyPerformanceMetrics(String employeeId, DateTime month) async {
    final List<Map<String, dynamic>> attendance = await getMonthlyAttendance(employeeId, month);
    final List<Map<String, dynamic>> leave = await getMonthlyLeave(employeeId, month);
    final List<Map<String, dynamic>> tasks = await getMonthlyTasks(employeeId, month);
    
    // Calculate metrics
    final int attendanceDays = attendance.length;
    final int leaveDays = leave.fold<int>(0, (total, item) => total + (item['days'] as int? ?? 0));
    final int tasksCompleted = tasks.length;
    
    // Get current values
    final DocumentSnapshot employeeDoc = await _firestore
        .collection('employees')
        .doc(employeeId)
        .get();
    
    final Map<String, dynamic>? employeeData = employeeDoc.data() as Map<String, dynamic>?;
    final int impactPoints = employeeData?['impactPoints'] as int? ?? 0;
    final int leaveBalance = employeeData?['leaveBalance'] as int? ?? 20;
    
    // Calculate attendance rate
    final DateTime startOfMonth = DateTime(month.year, month.month, 1);
    final DateTime endOfMonth = DateTime(month.year, month.month + 1, 0);
    int totalWorkingDays = 0;
    for (DateTime date = startOfMonth; date.isBefore(endOfMonth.add(const Duration(days: 1))); date = date.add(const Duration(days: 1))) {
      if (date.weekday != DateTime.saturday && date.weekday != DateTime.sunday) {
        totalWorkingDays++;
      }
    }
    final double attendanceRate = totalWorkingDays > 0 ? (attendanceDays / totalWorkingDays) * 100 : 0.0;
    
    // Calculate task percentage (completed / total)
    // Get all tasks for the month (completed and not completed)
    final QuerySnapshot allTasksSnapshot = await _firestore
        .collection('tasks')
        .where('assignedEmployees', arrayContains: employeeId)
        .get();
    
    // Filter by date range in memory to count total tasks in month
    int totalTasksInMonth = 0;
    for (final doc in allTasksSnapshot.docs) {
      final Map<String, dynamic>? data = doc.data() as Map<String, dynamic>?;
      final Timestamp? completedAt = data?['completedAt'] as Timestamp?;
      if (completedAt != null) {
        final DateTime completedDate = completedAt.toDate();
        if (completedDate.isAfter(startOfMonth.subtract(const Duration(days: 1))) &&
            completedDate.isBefore(endOfMonth.add(const Duration(days: 1)))) {
          totalTasksInMonth++;
        }
      }
    }
    final double taskPercentage = totalTasksInMonth > 0 ? (tasksCompleted / totalTasksInMonth) * 100 : 0.0;
    
    return {
      'attendanceDays': attendanceDays,
      'leaveDays': leaveDays,
      'tasksCompleted': tasksCompleted,
      'taskPercentage': taskPercentage,
      'attendanceRate': attendanceRate,
      'leaveBalance': leaveBalance,
      'impactPoints': impactPoints,
    };
  }
}

