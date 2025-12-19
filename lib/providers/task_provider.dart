// task_provider.dart
// Provider/Controller for real-time task data binding
// Provides clean interface between TaskService and UI

import 'package:flutter/material.dart';
import '../services/task_service.dart';
import '../models/task_model.dart';

class TaskProvider extends ChangeNotifier {
  final TaskService _taskService = TaskService();

  /// Get real-time stream of tasks for an employee
  /// Queries Firestore: collection("tasks").where("assignedEmployees", arrayContains: employeeId)
  /// Returns a stream that updates automatically when tasks change in Firestore
  /// Finds tasks where the employeeId appears in the assignedEmployees array
  Stream<List<TaskModel>> getTasks(String employeeId) {
    print('═══════════════════════════════════════════════════════════');
    print('TaskProvider: getTasks() called');
    print('TaskProvider: employeeId: "$employeeId"');
    print('TaskProvider: employeeId length: ${employeeId.length}');
    print('TaskProvider: employeeId isEmpty: ${employeeId.isEmpty}');
    print('═══════════════════════════════════════════════════════════');
    
    if (employeeId.isEmpty) {
      print('TaskProvider: ❌ ERROR - employeeId is empty, returning empty stream');
      return Stream.value(<TaskModel>[]);
    }

    print('TaskProvider: Delegating to TaskService.getEmployeeTasks()');
    final Stream<List<TaskModel>> stream = _taskService.getEmployeeTasks(employeeId);
    print('TaskProvider: Stream created, returning to UI');
    return stream;
  }
}

