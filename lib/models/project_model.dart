// project_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';

/// Project model for employee project assignments
/// Maps to employees/<uid>/projects/<projectId> documents
class ProjectModel {
  final String projectId; // Document ID in employees/<uid>/projects subcollection
  final String title;
  final String description;
  final Timestamp? deadline;
  final String status; // pending | in_progress | completed
  final Timestamp? assignedAt; // When project was assigned to employee
  final Timestamp? updatedAt;
  final Timestamp? createdAt;
  final Timestamp? completedAt;
  final String? assignedBy; // Admin/assigner UID (optional)
  final String assignedTo; // Employee UID

  ProjectModel({
    required this.projectId,
    required this.title,
    required this.description,
    this.deadline,
    required this.status,
    this.assignedAt,
    this.updatedAt,
    this.createdAt,
    this.completedAt,
    this.assignedBy,
    required this.assignedTo,
  });

  /// Create ProjectModel from Firestore document
  factory ProjectModel.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return ProjectModel(
      projectId: doc.id,
      title: data['title'] as String? ?? '',
      description: data['description'] as String? ?? '',
      deadline: data['deadline'] as Timestamp?,
      status: data['status'] as String? ?? 'pending',
      assignedAt: data['assignedAt'] as Timestamp?,
      updatedAt: data['updatedAt'] as Timestamp?,
      createdAt: data['createdAt'] as Timestamp?,
      completedAt: data['completedAt'] as Timestamp?,
      assignedBy: data['assignedBy'] as String?,
      assignedTo: data['assignedTo'] as String? ?? '',
    );
  }

  /// Convert to Map for Firestore writes
  Map<String, dynamic> toMap() {
    return {
      'projectId': projectId,
      'title': title,
      'description': description,
      if (deadline != null) 'deadline': deadline,
      'status': status,
      if (assignedAt != null) 'assignedAt': assignedAt,
      if (updatedAt != null) 'updatedAt': updatedAt,
      if (createdAt != null) 'createdAt': createdAt,
      if (completedAt != null) 'completedAt': completedAt,
      if (assignedBy != null) 'assignedBy': assignedBy,
      'assignedTo': assignedTo,
    };
  }
}

