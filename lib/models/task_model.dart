// task_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class TaskModel {
  final String id; // Document ID in /tasks collection
  final String projectId; // Original project ID (may be same as id or different)
  final String title;
  final String description;
  final String assignedTo; // Employee UID (for UI compatibility, derived from assignedEmployees)
  final List<String> assignedEmployees; // Array of employee IDs assigned to this task
  final String? employeeId; // Single employee ID (for Dashboard today's tasks query)
  final String? assignedBy; // Admin/assigner UID (optional, backward compatibility)
  final String? createdBy; // Admin who created the task
  final String status; // pending | in_progress | completed
  final String? assignedDate; // YYYY-MM-DD format for filtering today's tasks
  final Timestamp? createdAt;
  final Timestamp? assignedAt; // When project was assigned to employee
  final Timestamp? startedAt; // When employee started the task
  final Timestamp? completedAt;
  final Timestamp? deadline;
  final Timestamp? updatedAt;

  TaskModel({
    required this.id,
    required this.projectId,
    required this.title,
    required this.description,
    required this.assignedTo,
    required this.assignedEmployees,
    this.employeeId,
    this.assignedBy,
    this.createdBy,
    required this.status,
    this.assignedDate,
    this.createdAt,
    this.assignedAt,
    this.startedAt,
    this.completedAt,
    this.deadline,
    this.updatedAt,
  });

  /// Factory constructor from Firestore DocumentSnapshot
  factory TaskModel.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>?;
    if (data == null) {
      print('TaskModel: ❌ ERROR - Document ${doc.id} has null data');
      throw Exception('TaskModel.fromDoc: Document data is null');
    }
    
    print('TaskModel: Parsing document ${doc.id}');
    print('TaskModel: Available fields: ${data.keys.toList()}');
    
    // Support React Admin field names: projectTitle, projectDescription
    // Also support legacy field names: title, description
    final String? projectTitle = data['projectTitle'] as String?;
    final String? titleLegacy = data['title'] as String?;
    final String title = projectTitle ?? titleLegacy ?? '';
    
    final String? projectDescription = data['projectDescription'] as String?;
    final String? descriptionLegacy = data['description'] as String?;
    final String description = projectDescription ?? descriptionLegacy ?? '';
    
    print('TaskModel: title from projectTitle: "$projectTitle", from title: "$titleLegacy", final: "$title"');
    print('TaskModel: description from projectDescription: "$projectDescription", from description: "$descriptionLegacy", final: "$description"');
    
    // Support taskId field from React Admin (may be in data or use doc.id)
    final String? taskIdFromData = data['taskId'] as String?;
    final String taskId = taskIdFromData ?? doc.id;
    print('TaskModel: taskId from data: "$taskIdFromData", from doc.id: "${doc.id}", final: "$taskId"');
    
    // Support both new structure (assignedEmployees array) and old structure (assignedTo string)
    List<String> assignedEmployeesList = [];
    String assignedToValue = '';
    
    // Get employeeId from React Admin (required field)
    final String? employeeIdValue = data['employeeId'] as String?;
    print('TaskModel: employeeId from data: "$employeeIdValue"');
    
    if (data['assignedEmployees'] != null) {
      // New structure: assignedEmployees is an array
      final List<dynamic> assignedList = data['assignedEmployees'] as List<dynamic>;
      assignedEmployeesList = assignedList.map((e) => e.toString()).toList();
      // Use first employee ID for backward compatibility with UI
      assignedToValue = assignedEmployeesList.isNotEmpty ? assignedEmployeesList.first : (employeeIdValue ?? '');
      print('TaskModel: Using assignedEmployees array: $assignedEmployeesList');
    } else if (data['assignedTo'] != null) {
      // Old structure: assignedTo is a string
      assignedToValue = data['assignedTo'] as String? ?? '';
      assignedEmployeesList = assignedToValue.isNotEmpty ? [assignedToValue] : [];
      print('TaskModel: Using assignedTo field: "$assignedToValue"');
    } else if (employeeIdValue != null) {
      // React Admin structure: employeeId field
      assignedToValue = employeeIdValue;
      assignedEmployeesList = [employeeIdValue];
      print('TaskModel: Using employeeId field: "$employeeIdValue"');
    } else {
      print('TaskModel: ⚠️ No employee assignment found (assignedEmployees, assignedTo, or employeeId)');
    }
    
    // Safe Timestamp conversion for assignedAt (React Admin writes this as Timestamp)
    final dynamic assignedAtRaw = data['assignedAt'];
    print('TaskModel: assignedAt raw value: $assignedAtRaw (type: ${assignedAtRaw?.runtimeType})');
    final Timestamp? assignedAtTimestamp = _parseTimestamp(assignedAtRaw);
    print('TaskModel: assignedAt parsed: $assignedAtTimestamp');
    
    // Parse deadline (Timestamp)
    final dynamic deadlineRaw = data['deadline'];
    print('TaskModel: deadline raw value: $deadlineRaw (type: ${deadlineRaw?.runtimeType})');
    final Timestamp? deadlineTimestamp = _parseTimestamp(deadlineRaw);
    print('TaskModel: deadline parsed: $deadlineTimestamp');
    
    // Parse createdAt (Timestamp)
    final dynamic createdAtRaw = data['createdAt'];
    print('TaskModel: createdAt raw value: $createdAtRaw (type: ${createdAtRaw?.runtimeType})');
    final Timestamp? createdAtTimestamp = _parseTimestamp(createdAtRaw);
    print('TaskModel: createdAt parsed: $createdAtTimestamp');
    
    // Parse createdBy (String)
    final String? createdByValue = data['createdBy'] as String?;
    print('TaskModel: createdBy: "$createdByValue"');
    
    // Parse status with fallback
    final String? statusRaw = data['status'] as String?;
    final String status = statusRaw ?? 'pending';
    print('TaskModel: status: "$statusRaw" -> "$status"');
    
    final TaskModel model = TaskModel(
      id: doc.id,
      projectId: data['projectId'] as String? ?? taskId, // Use projectId if exists, else taskId/doc.id
      title: title,
      description: description,
      assignedTo: assignedToValue,
      assignedEmployees: assignedEmployeesList,
      employeeId: employeeIdValue, // Single employee ID field from React Admin
      assignedBy: data['assignedBy'] as String?,
      createdBy: data['createdBy'] as String?,
      status: status,
      assignedDate: data['assignedDate'] as String?, // YYYY-MM-DD format
      createdAt: createdAtTimestamp, // Safe Timestamp conversion
      assignedAt: assignedAtTimestamp, // Safe Timestamp conversion
      startedAt: _parseTimestamp(data['startedAt']),
      completedAt: _parseTimestamp(data['completedAt']),
      deadline: deadlineTimestamp, // Safe Timestamp conversion
      updatedAt: _parseTimestamp(data['updatedAt']),
    );
    
    print('TaskModel: ✅ Successfully created TaskModel for document ${doc.id}');
    return model;
  }

  /// Helper to parse timestamp from various formats (Timestamp, String, null)
  /// Safely converts Firestore Timestamp to Timestamp object
  /// Handles null, Timestamp objects, and Map representations
  static Timestamp? _parseTimestamp(dynamic value) {
    if (value == null) {
      return null;
    }
    
    if (value is Timestamp) {
      return value;
    }
    
    // Handle Map (sometimes Firestore returns Timestamp as Map in some contexts)
    if (value is Map) {
      try {
        // Try to reconstruct Timestamp from Map if it has seconds and nanoseconds
        if (value.containsKey('seconds') || value.containsKey('_seconds')) {
          final int seconds = value['seconds'] as int? ?? value['_seconds'] as int? ?? 0;
          final int nanoseconds = value['nanoseconds'] as int? ?? value['_nanoseconds'] as int? ?? 0;
          return Timestamp(seconds, nanoseconds);
        }
      } catch (e) {
        print('TaskModel: ⚠️ Error parsing Timestamp from Map: $e');
        // If conversion fails, return null
        return null;
      }
    }
    
    // For String or other types, return null (Firestore should use Timestamp)
    if (value is String) {
      print('TaskModel: ⚠️ Timestamp is stored as String, cannot parse: "$value"');
    } else {
      print('TaskModel: ⚠️ Timestamp has unexpected type: ${value.runtimeType}');
    }
    return null;
  }
  
  /// Convert assignedAt Timestamp to DateTime safely
  DateTime? get assignedAtDate {
    return assignedAt?.toDate();
  }
  
  /// Factory constructor from Map (for compatibility with React Admin and other sources)
  /// Supports both React Admin field names (projectTitle, projectDescription) and legacy names (title, description)
  factory TaskModel.fromMap(Map<String, dynamic> data, {String? documentId}) {
    // Support React Admin field names: projectTitle, projectDescription
    // Also support legacy field names: title, description
    final String title = data['projectTitle'] as String? ?? 
                        data['title'] as String? ?? 
                        '';
    final String description = data['projectDescription'] as String? ?? 
                             data['description'] as String? ?? 
                             '';
    
    // Support taskId field from React Admin (may be in data or use documentId)
    final String taskId = data['taskId'] as String? ?? documentId ?? '';
    
    // Get employeeId from React Admin (required field)
    final String? employeeIdValue = data['employeeId'] as String?;
    
    // Support both new structure (assignedEmployees array) and old structure (assignedTo string)
    List<String> assignedEmployeesList = [];
    String assignedToValue = '';
    
    if (data['assignedEmployees'] != null) {
      final List<dynamic> assignedList = data['assignedEmployees'] as List<dynamic>;
      assignedEmployeesList = assignedList.map((e) => e.toString()).toList();
      assignedToValue = assignedEmployeesList.isNotEmpty ? assignedEmployeesList.first : (employeeIdValue ?? '');
    } else if (data['assignedTo'] != null) {
      assignedToValue = data['assignedTo'] as String? ?? '';
      assignedEmployeesList = assignedToValue.isNotEmpty ? [assignedToValue] : [];
    } else if (employeeIdValue != null) {
      assignedToValue = employeeIdValue;
      assignedEmployeesList = [employeeIdValue];
    }
    
    // Safe Timestamp conversion for assignedAt (React Admin writes this as Timestamp)
    final Timestamp? assignedAtTimestamp = _parseTimestamp(data['assignedAt']);
    
    return TaskModel(
      id: documentId ?? taskId,
      projectId: data['projectId'] as String? ?? taskId,
      title: title,
      description: description,
      assignedTo: assignedToValue,
      assignedEmployees: assignedEmployeesList,
      employeeId: employeeIdValue,
      assignedBy: data['assignedBy'] as String?,
      createdBy: data['createdBy'] as String?,
      status: data['status'] as String? ?? 'pending',
      assignedDate: data['assignedDate'] as String?,
      createdAt: _parseTimestamp(data['createdAt']),
      assignedAt: assignedAtTimestamp,
      startedAt: _parseTimestamp(data['startedAt']),
      completedAt: _parseTimestamp(data['completedAt']),
      deadline: _parseTimestamp(data['deadline']),
      updatedAt: _parseTimestamp(data['updatedAt']),
    );
  }
}

