// notification_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationModel {
  final String id;
  final String employeeId;
  final String title;
  final String message;
  final String category; // "task", "attendance", "announcement"
  final String? projectId;
  final Map<String, dynamic>? data;
  final bool isRead;
  final Timestamp timestamp;

  NotificationModel({
    required this.id,
    required this.employeeId,
    required this.title,
    required this.message,
    required this.category,
    this.projectId,
    this.data,
    required this.isRead,
    required this.timestamp,
  });

  factory NotificationModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return NotificationModel(
      id: doc.id,
      employeeId: data['employeeId'] ?? '',
      title: data['title'] ?? '',
      message: data['message'] ?? '',
      category: data['category'] ?? '',
      projectId: data['projectId'] as String?,
      data: data['data'] as Map<String, dynamic>?,
      isRead: data['isRead'] ?? false,
      timestamp: data['timestamp'] as Timestamp? ?? Timestamp.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'employeeId': employeeId,
      'title': title,
      'message': message,
      'category': category,
      if (projectId != null) 'projectId': projectId,
      if (data != null) 'data': data,
      'isRead': isRead,
      'timestamp': timestamp,
    };
  }

  NotificationModel copyWith({
    String? id,
    String? employeeId,
    String? title,
    String? message,
    String? category,
    String? projectId,
    Map<String, dynamic>? data,
    bool? isRead,
    Timestamp? timestamp,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      employeeId: employeeId ?? this.employeeId,
      title: title ?? this.title,
      message: message ?? this.message,
      category: category ?? this.category,
      projectId: projectId ?? this.projectId,
      data: data ?? this.data,
      isRead: isRead ?? this.isRead,
      timestamp: timestamp ?? this.timestamp,
    );
  }
}

