import 'package:cloud_firestore/cloud_firestore.dart';

/// LeaveRequestModel - Represents a leave request in Firestore
/// Stored in employees/<uid>/leaves/<leaveId> subcollection
class LeaveRequestModel {
  final String id; // Document ID in employees/<uid>/leaves subcollection
  final String leaveId; // Leave ID (may be same as id or different)
  final String employeeId;
  final String employeeName;
  final String leaveType;
  final DateTime startDate;
  final DateTime endDate;
  final String reason;
  final int totalDays; // Changed from 'days' to 'totalDays'
  final String status; // 'pending', 'approved', 'rejected'
  final String? supportingFileUrl;
  final DateTime createdAt;
  final DateTime? updatedAt; // New field
  final String? approvedBy;
  final String? rejectionReason;
  final String? adminNote; // New field

  LeaveRequestModel({
    required this.id,
    required this.leaveId,
    required this.employeeId,
    required this.employeeName,
    required this.leaveType,
    required this.startDate,
    required this.endDate,
    required this.reason,
    required this.totalDays,
    required this.status,
    this.supportingFileUrl,
    required this.createdAt,
    this.updatedAt,
    this.approvedBy,
    this.rejectionReason,
    this.adminNote,
  });

  /// Create LeaveRequestModel from Firestore document
  factory LeaveRequestModel.fromFirestore(DocumentSnapshot doc) {
    final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    
    return LeaveRequestModel(
      id: doc.id,
      leaveId: data['leaveId'] as String? ?? doc.id, // Use leaveId if exists, else doc.id
      employeeId: data['employeeId'] as String? ?? '',
      employeeName: data['employeeName'] as String? ?? '',
      leaveType: data['leaveType'] as String? ?? '',
      startDate: (data['startDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      endDate: (data['endDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      reason: data['reason'] as String? ?? '',
      totalDays: (data['totalDays'] as num?)?.toInt() ?? (data['days'] as num?)?.toInt() ?? 0, // Support both 'totalDays' and 'days' for backward compatibility
      status: data['status'] as String? ?? 'pending',
      supportingFileUrl: data['supportingFileUrl'] as String?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      approvedBy: data['approvedBy'] as String?,
      rejectionReason: data['rejectionReason'] as String?,
      adminNote: data['adminNote'] as String?,
    );
  }

  /// Convert LeaveRequestModel to Map for Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'leaveId': leaveId,
      'employeeId': employeeId,
      'employeeName': employeeName,
      'leaveType': leaveType,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'reason': reason,
      'totalDays': totalDays,
      'status': status,
      if (supportingFileUrl != null) 'supportingFileUrl': supportingFileUrl,
      'createdAt': Timestamp.fromDate(createdAt),
      if (updatedAt != null) 'updatedAt': Timestamp.fromDate(updatedAt!),
      if (approvedBy != null) 'approvedBy': approvedBy,
      if (rejectionReason != null) 'rejectionReason': rejectionReason,
      if (adminNote != null) 'adminNote': adminNote,
    };
  }

  /// Create a copy with updated fields
  LeaveRequestModel copyWith({
    String? id,
    String? leaveId,
    String? employeeId,
    String? employeeName,
    String? leaveType,
    DateTime? startDate,
    DateTime? endDate,
    String? reason,
    int? totalDays,
    String? status,
    String? supportingFileUrl,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? approvedBy,
    String? rejectionReason,
    String? adminNote,
  }) {
    return LeaveRequestModel(
      id: id ?? this.id,
      leaveId: leaveId ?? this.leaveId,
      employeeId: employeeId ?? this.employeeId,
      employeeName: employeeName ?? this.employeeName,
      leaveType: leaveType ?? this.leaveType,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      reason: reason ?? this.reason,
      totalDays: totalDays ?? this.totalDays,
      status: status ?? this.status,
      supportingFileUrl: supportingFileUrl ?? this.supportingFileUrl,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      approvedBy: approvedBy ?? this.approvedBy,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      adminNote: adminNote ?? this.adminNote,
    );
  }

  /// Format date range for display
  String get dateRange {
    final List<String> months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    
    if (startDate.year == endDate.year && startDate.month == endDate.month && startDate.day == endDate.day) {
      // Same day
      return '${months[startDate.month - 1]} ${startDate.day}, ${startDate.year}';
    } else if (startDate.year == endDate.year && startDate.month == endDate.month) {
      // Same month
      return '${months[startDate.month - 1]} ${startDate.day}-${endDate.day}, ${startDate.year}';
    } else if (startDate.year == endDate.year) {
      // Same year
      return '${months[startDate.month - 1]} ${startDate.day} - ${months[endDate.month - 1]} ${endDate.day}, ${startDate.year}';
    } else {
      // Different years
      return '${months[startDate.month - 1]} ${startDate.day}, ${startDate.year} - ${months[endDate.month - 1]} ${endDate.day}, ${endDate.year}';
    }
  }
}

