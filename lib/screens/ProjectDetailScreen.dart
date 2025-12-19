// ProjectDetailScreen.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/task_model.dart';
import '../services/task_service.dart';

class ProjectDetailScreen extends StatelessWidget {
  final String projectId;

  const ProjectDetailScreen({super.key, required this.projectId});

  @override
  Widget build(BuildContext context) {
    final TaskService taskService = TaskService();
    final String? uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Project Details'),
        ),
        body: const Center(
          child: Text('Please log in to view project details'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Project Details'),
      ),
      body: FutureBuilder<TaskModel?>(
        future: taskService.fetchTask(uid, projectId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data == null) {
            return const Center(
              child: Text('Project not found'),
            );
          }

          final TaskModel task = snapshot.data!;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  task.description,
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 24),
                _DetailRow(
                  label: 'Status',
                  value: task.status,
                ),
                if (task.deadline != null)
                  _DetailRow(
                    label: 'Deadline',
                    value: _formatTimestamp(task.deadline!),
                  ),
                if (task.createdAt != null)
                  _DetailRow(
                    label: 'Created',
                    value: _formatTimestamp(task.createdAt!),
                  ),
                if (task.completedAt != null)
                  _DetailRow(
                    label: 'Completed',
                    value: _formatTimestamp(task.completedAt!),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  String _formatTimestamp(Timestamp timestamp) {
    final DateTime date = timestamp.toDate();
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.grey,
              ),
            ),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }
}

