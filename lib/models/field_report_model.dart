import 'package:cloud_firestore/cloud_firestore.dart';

/// FieldReportModel - Represents a field report in Firestore
class FieldReportModel {
  final String id;
  final String employeeId;
  final String employeeName;
  final String projectId;
  final String department;
  final int benefitedPeople;
  final String resources;
  final String fieldNotes;
  final String? photoUrl;
  final String status; // 'submitted', 'draft', etc.
  final DateTime createdAt;

  FieldReportModel({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    required this.projectId,
    required this.department,
    required this.benefitedPeople,
    required this.resources,
    required this.fieldNotes,
    this.photoUrl,
    required this.status,
    required this.createdAt,
  });

  /// Create FieldReportModel from Firestore document
  factory FieldReportModel.fromFirestore(DocumentSnapshot doc) {
    final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    
    return FieldReportModel(
      id: doc.id,
      employeeId: data['employeeId'] as String? ?? '',
      employeeName: data['employeeName'] as String? ?? '',
      projectId: data['projectId'] as String? ?? '',
      department: data['department'] as String? ?? '',
      benefitedPeople: (data['benefitedPeople'] as num?)?.toInt() ?? 0,
      resources: data['resources'] as String? ?? '',
      fieldNotes: data['fieldNotes'] as String? ?? '',
      photoUrl: data['photoUrl'] as String?,
      status: data['status'] as String? ?? 'submitted',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  /// Convert FieldReportModel to Map for Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'employeeId': employeeId,
      'employeeName': employeeName,
      'projectId': projectId,
      'department': department,
      'benefitedPeople': benefitedPeople,
      'resources': resources,
      'fieldNotes': fieldNotes,
      if (photoUrl != null) 'photoUrl': photoUrl,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  /// Create a copy with updated fields
  FieldReportModel copyWith({
    String? id,
    String? employeeId,
    String? employeeName,
    String? projectId,
    String? department,
    int? benefitedPeople,
    String? resources,
    String? fieldNotes,
    String? photoUrl,
    String? status,
    DateTime? createdAt,
  }) {
    return FieldReportModel(
      id: id ?? this.id,
      employeeId: employeeId ?? this.employeeId,
      employeeName: employeeName ?? this.employeeName,
      projectId: projectId ?? this.projectId,
      department: department ?? this.department,
      benefitedPeople: benefitedPeople ?? this.benefitedPeople,
      resources: resources ?? this.resources,
      fieldNotes: fieldNotes ?? this.fieldNotes,
      photoUrl: photoUrl ?? this.photoUrl,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

/// ProjectModel - Represents a project assigned to an employee
class ProjectModel {
  final String id;
  final String name;
  final String description;
  final String status; // 'in_process', 'completed', 'pending'
  final List<String> assignedEmployees; // List of employee UIDs
  final DateTime? completedAt;
  final DateTime createdAt;

  ProjectModel({
    required this.id,
    required this.name,
    required this.description,
    required this.status,
    required this.assignedEmployees,
    this.completedAt,
    required this.createdAt,
  });

  /// Create ProjectModel from Firestore document
  factory ProjectModel.fromFirestore(DocumentSnapshot doc) {
    final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    
    final List<String> assignedEmployees = [];
    if (data['assignedEmployees'] != null) {
      if (data['assignedEmployees'] is List) {
        assignedEmployees.addAll(
          (data['assignedEmployees'] as List).map((e) => e.toString()),
        );
      }
    }
    
    return ProjectModel(
      id: doc.id,
      name: data['name'] as String? ?? '',
      description: data['description'] as String? ?? '',
      status: data['status'] as String? ?? 'pending',
      assignedEmployees: assignedEmployees,
      completedAt: (data['completedAt'] as Timestamp?)?.toDate(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  /// Check if employee is assigned to this project
  bool isAssignedTo(String employeeId) {
    return assignedEmployees.contains(employeeId);
  }
}

