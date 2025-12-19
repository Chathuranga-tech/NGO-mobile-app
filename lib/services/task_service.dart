// task_service.dart

import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../models/task_model.dart';

class TaskService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Stream all tasks assigned to employee uid from /tasks collection (real-time)
  /// Queries tasks where assignedEmployees array contains the employeeId
  /// Returns a stream that always emits (never null) - emits empty list if no tasks or on error
  /// Real-time stream of tasks assigned to employee
  /// Queries tasks where assignedEmployees array contains the employeeId
  /// Returns a stream that always emits (never null) - emits empty list if no tasks or on error
  /// This method matches the pattern: collection("tasks").where("assignedEmployees", arrayContains: employeeId)
  Stream<List<TaskModel>> getEmployeeTasks(String employeeId) {
    // Validate employeeId
    if (employeeId.isEmpty) {
      print('TaskService: ERROR - employeeId is empty for getEmployeeTasks, returning empty stream');
      return Stream.value(<TaskModel>[]);
    }

    print('═══════════════════════════════════════════════════════════');
    print('TaskService: getEmployeeTasks - STARTING QUERY');
    print('═══════════════════════════════════════════════════════════');
    print('TaskService: Query Path: collection("tasks")');
    print('TaskService: Query Filter: where("assignedEmployees", arrayContains: "$employeeId")');
    print('TaskService: Employee ID (exact value): "$employeeId"');
    print('TaskService: Employee ID length: ${employeeId.length}');
    print('TaskService: Employee ID type: ${employeeId.runtimeType}');
    print('TaskService: Query Type: arrayContains (searching in assignedEmployees array)');
    print('═══════════════════════════════════════════════════════════');

    try {
      // Use StreamController to ensure stream always emits, even on error
      final StreamController<List<TaskModel>> controller = StreamController<List<TaskModel>>.broadcast();
      
      // DIAGNOSTIC: First, fetch ALL tasks to see what's actually in Firestore
      _db.collection('tasks').limit(10).get().then((QuerySnapshot allTasksSnapshot) {
        print('═══════════════════════════════════════════════════════════');
        print('TaskService: DIAGNOSTIC - Fetching ALL tasks from Firestore');
        print('TaskService: Total tasks in collection: ${allTasksSnapshot.docs.length}');
        print('═══════════════════════════════════════════════════════════');
        
        for (final DocumentSnapshot doc in allTasksSnapshot.docs) {
          final Map<String, dynamic>? docData = doc.data() as Map<String, dynamic>?;
          if (docData != null) {
            print('TaskService: Document ID: ${doc.id}');
            print('TaskService: All fields in document: ${docData.keys.toList()}');
            
            // Check assignedEmployees array
            final dynamic assignedEmployeesRaw = docData['assignedEmployees'];
            if (assignedEmployeesRaw != null) {
              if (assignedEmployeesRaw is List) {
                final List<String> assignedEmployeesList = assignedEmployeesRaw.map((e) => e.toString()).toList();
                print('TaskService: assignedEmployees array: $assignedEmployeesList');
                print('TaskService: assignedEmployees array length: ${assignedEmployeesList.length}');
                print('TaskService: Is employeeId "$employeeId" in assignedEmployees? ${assignedEmployeesList.contains(employeeId)}');
              } else {
                print('TaskService: ⚠️ assignedEmployees is not a List, type: ${assignedEmployeesRaw.runtimeType}');
              }
            } else {
              print('TaskService: ⚠️ assignedEmployees field is null or missing');
            }
            
            // Also check employeeId field for backward compatibility
            if (docData.containsKey('employeeId')) {
              print('TaskService: employeeId field value: "${docData['employeeId']}" (type: ${docData['employeeId'].runtimeType})');
            }
            
            print('TaskService: projectTitle: "${docData['projectTitle']}"');
            print('TaskService: status: "${docData['status']}"');
            print('TaskService: Full document data: $docData');
            print('───────────────────────────────────────────────────────');
          }
        }
        print('═══════════════════════════════════════════════════════════');
      }).catchError((error) {
        print('TaskService: ERROR in diagnostic query: $error');
      });
      
      // Start listening to Firestore - query by assignedEmployees array
      // Uses arrayContains to find tasks where the employeeId is in the assignedEmployees array
      final StreamSubscription<QuerySnapshot> subscription = _db
          .collection('tasks')
          .where('assignedEmployees', arrayContains: employeeId)
          .snapshots()
          .listen(
            (QuerySnapshot snapshot) {
              try {
                print('═══════════════════════════════════════════════════════════');
                print('TaskService: QUERY RESULT RECEIVED');
                print('TaskService: Number of documents returned: ${snapshot.docs.length}');
                print('TaskService: Query employeeId: "$employeeId"');
                print('TaskService: Snapshot metadata - fromCache: ${snapshot.metadata.isFromCache}, hasPendingWrites: ${snapshot.metadata.hasPendingWrites}');
                print('═══════════════════════════════════════════════════════════');
                
                if (snapshot.docs.isEmpty) {
                  print('TaskService: ⚠️ NO TASKS FOUND for employeeId: "$employeeId"');
                  print('TaskService: This could mean:');
                  print('TaskService:   1. No tasks exist where assignedEmployees array contains this employeeId');
                  print('TaskService:   2. The assignedEmployees field name is different in Firestore');
                  print('TaskService:   3. The employeeId value in the array is stored differently (case, whitespace, etc.)');
                  print('TaskService:   4. Firestore security rules are blocking the query');
                  print('TaskService:   5. The assignedEmployees field is not an array');
                  print('TaskService: Check the diagnostic output above to see actual Firestore data');
                  controller.add(<TaskModel>[]);
                  return;
                }
                
                print('TaskService: Processing ${snapshot.docs.length} task documents...');
                
                final List<TaskModel> tasks = snapshot.docs
                    .map((DocumentSnapshot doc) {
                      try {
                        // Log raw document data BEFORE parsing
                        final Map<String, dynamic>? docData = doc.data() as Map<String, dynamic>?;
                        if (docData != null) {
                          print('───────────────────────────────────────────────────────');
                          print('TaskService: Document ID: ${doc.id}');
                          print('TaskService: All field names: ${docData.keys.toList()}');
                          print('TaskService: Raw document data: $docData');
                          
                          // Log assignedEmployees array
                          final dynamic assignedEmployeesRaw = docData['assignedEmployees'];
                          if (assignedEmployeesRaw != null && assignedEmployeesRaw is List) {
                            final List<String> assignedEmployeesList = assignedEmployeesRaw.map((e) => e.toString()).toList();
                            print('TaskService: assignedEmployees array: $assignedEmployeesList');
                            print('TaskService: assignedEmployees contains "$employeeId": ${assignedEmployeesList.contains(employeeId)}');
                          } else {
                            print('TaskService: ⚠️ assignedEmployees is null or not a List: $assignedEmployeesRaw');
                          }
                          
                          // Log other fields
                          print('TaskService: employeeId field value: "${docData['employeeId']}"');
                          print('TaskService: projectTitle field value: "${docData['projectTitle']}"');
                          print('TaskService: projectDescription field value: "${docData['projectDescription']}"');
                          print('TaskService: status field value: "${docData['status']}"');
                          print('TaskService: assignedAt field value: ${docData['assignedAt']} (type: ${docData['assignedAt']?.runtimeType})');
                          print('TaskService: deadline field value: ${docData['deadline']} (type: ${docData['deadline']?.runtimeType})');
                          print('TaskService: createdAt field value: ${docData['createdAt']} (type: ${docData['createdAt']?.runtimeType})');
                          print('TaskService: createdBy field value: "${docData['createdBy']}"');
                          print('TaskService: taskId field value: "${docData['taskId']}"');
                        } else {
                          print('TaskService: ⚠️ Document ${doc.id} has null data');
                        }
                        
                        final TaskModel task = TaskModel.fromDoc(doc);
                        print('TaskService: ✅ Successfully parsed task ${doc.id}');
                        print('TaskService:    - title: "${task.title}"');
                        print('TaskService:    - description: "${task.description}"');
                        print('TaskService:    - status: "${task.status}"');
                        print('TaskService:    - employeeId: "${task.employeeId}"');
                        print('TaskService:    - assignedEmployees: ${task.assignedEmployees}');
                        print('TaskService:    - assignedAt: ${task.assignedAt}');
                        print('TaskService:    - deadline: ${task.deadline}');
                        print('TaskService:    - createdAt: ${task.createdAt}');
                        print('TaskService:    - createdBy: "${task.createdBy}"');
                        print('───────────────────────────────────────────────────────');
                        return task;
                      } catch (e, stackTrace) {
                        print('TaskService: ❌ ERROR parsing task document ${doc.id}: $e');
                        print('TaskService: Stack trace: $stackTrace');
                        final Map<String, dynamic>? docData = doc.data() as Map<String, dynamic>?;
                        if (docData != null) {
                          print('TaskService: Document data keys: ${docData.keys.toList()}');
                          print('TaskService: Full document data: $docData');
                        } else {
                          print('TaskService: Document data is null');
                        }
                        return null;
                      }
                    })
                    .where((TaskModel? task) => task != null)
                    .cast<TaskModel>()
                    .toList();
                
                // Sort manually by assignedAt or createdAt descending (newest first)
                tasks.sort((a, b) {
                  // Prefer assignedAt if available (React Admin writes this)
                  final Timestamp? aTime = a.assignedAt ?? a.createdAt;
                  final Timestamp? bTime = b.assignedAt ?? b.createdAt;
                  
                  if (aTime == null && bTime == null) return 0;
                  if (aTime == null) return 1;
                  if (bTime == null) return -1;
                  return bTime.compareTo(aTime);
                });
                
                print('═══════════════════════════════════════════════════════════');
                print('TaskService: ✅ Successfully parsed and sorted ${tasks.length} tasks');
                print('TaskService: Returning ${tasks.length} tasks to UI');
                print('═══════════════════════════════════════════════════════════');
                controller.add(tasks);
              } catch (e, stackTrace) {
                print('TaskService: ❌ ERROR processing snapshot: $e');
                print('TaskService: Stack trace: $stackTrace');
                controller.add(<TaskModel>[]); // Emit empty list on error
              }
            },
            onError: (error, stackTrace) {
              print('═══════════════════════════════════════════════════════════');
              print('TaskService: ❌ ERROR in getEmployeeTasks stream');
              print('TaskService: Error: $error');
              print('TaskService: Error type: ${error.runtimeType}');
              print('TaskService: Stack trace: $stackTrace');
              print('═══════════════════════════════════════════════════════════');
              
              // Handle permission errors
              if (error.toString().contains('permission-denied')) {
                print('TaskService: 🔒 PERMISSION DENIED');
                print('TaskService: Check Firestore security rules for /tasks collection');
                print('TaskService: Required rule:');
                print('TaskService:   match /tasks/{taskId} {');
                print('TaskService:     allow read: if request.auth != null;');
                print('TaskService:   }');
              } else if (error.toString().contains('index')) {
                print('TaskService: 📊 INDEX ERROR');
                print('TaskService: Error: $error');
                print('TaskService: You may need to create a composite index in Firestore Console');
                print('TaskService: Index fields: employeeId (Ascending)');
              } else {
                print('TaskService: ❓ UNKNOWN ERROR in getEmployeeTasks stream: $error');
              }
              
              // Emit empty list on error to keep stream alive
              controller.add(<TaskModel>[]);
            },
          );
      
      // Clean up subscription when stream is closed
      controller.onCancel = () {
        subscription.cancel();
      };
      
      return controller.stream;
    } catch (e) {
      print('TaskService: EXCEPTION creating getEmployeeTasks stream: $e');
      // Return a stream that emits empty list immediately
      return Stream.value(<TaskModel>[]);
    }
  }

  /// Legacy method - uses assignedEmployees array (for backward compatibility)
  /// Use getEmployeeTasks() for new code that queries by employeeId field
  Stream<List<TaskModel>> employeeTasksStream(String uid) {
    // Validate uid - MUST use FirebaseAuth.instance.currentUser!.uid
    if (uid.isEmpty) {
      print('TaskService: ERROR - employeeId is empty, returning empty stream');
      return Stream.value(<TaskModel>[]);
    }

    print('TaskService: Employee ID: $uid');
    print('TaskService: Starting stream for employeeId: $uid');
    print('TaskService: Query: collection("tasks").where("assignedEmployees", arrayContains: "$uid")');

    // Query without orderBy to avoid index requirement
    // We'll sort manually in the map function
    try {
      // Use StreamController to ensure stream always emits, even on error
      final StreamController<List<TaskModel>> controller = StreamController<List<TaskModel>>.broadcast();
      
      // Start listening to Firestore
      final StreamSubscription<QuerySnapshot> subscription = _db
          .collection('tasks')
          .where('assignedEmployees', arrayContains: uid)
          .snapshots()
          .listen(
            (QuerySnapshot snapshot) {
              try {
                print('TaskService: Received tasks: ${snapshot.docs.length}');
                print('TaskService: Query snapshot metadata: fromCache=${snapshot.metadata.isFromCache}, hasPendingWrites=${snapshot.metadata.hasPendingWrites}');
                
                final List<TaskModel> tasks = snapshot.docs
                    .map((DocumentSnapshot doc) {
                      try {
                        final TaskModel task = TaskModel.fromDoc(doc);
                        print('TaskService: Parsed task ${doc.id}: ${task.title} (status: ${task.status})');
                        return task;
                      } catch (e) {
                        print('TaskService: ERROR parsing task document ${doc.id}: $e');
                        print('TaskService: Document data: ${doc.data()}');
                        return null;
                      }
                    })
                    .where((TaskModel? task) => task != null)
                    .cast<TaskModel>()
                    .toList();
                
                // Sort manually by createdAt descending (newest first)
                tasks.sort((a, b) {
                  if (a.createdAt == null && b.createdAt == null) return 0;
                  if (a.createdAt == null) return 1;
                  if (b.createdAt == null) return -1;
                  return b.createdAt!.compareTo(a.createdAt!);
                });
                
                print('TaskService: Successfully parsed and sorted ${tasks.length} tasks');
                controller.add(tasks);
              } catch (e) {
                print('TaskService: ERROR processing snapshot: $e');
                controller.add(<TaskModel>[]); // Emit empty list on error
              }
            },
            onError: (error, stackTrace) {
              print('TaskService: ERROR in stream: $error');
              print('TaskService: Stack trace: $stackTrace');
              
              // Handle permission errors
              if (error.toString().contains('permission-denied')) {
                print('TaskService: PERMISSION DENIED - Check Firestore security rules for /tasks collection');
                print('TaskService: Required rule: match /tasks/{taskId} { allow read: if request.auth != null; }');
              } else if (error.toString().contains('index')) {
                print('TaskService: Index error (should not happen without orderBy): $error');
              } else {
                print('TaskService: Unknown error: $error');
              }
              
              // Emit empty list on error to keep stream alive
              controller.add(<TaskModel>[]);
            },
          );
      
      // Clean up subscription when stream is closed
      controller.onCancel = () {
        subscription.cancel();
      };
      
      return controller.stream;
    } catch (e) {
      print('TaskService: EXCEPTION creating stream: $e');
      // Return a stream that emits empty list immediately
      return Stream.value(<TaskModel>[]);
    }
  }

  /// Update task status: pending | in_progress | completed
  /// Updates /tasks/{taskId} document
  Future<void> updateProjectStatus(String uid, String taskId, String status) async {
    try {
      final Map<String, dynamic> updateData = {
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      
      // Add completedAt timestamp if status is completed
      if (status == 'completed') {
        updateData['completedAt'] = FieldValue.serverTimestamp();
      }
      
      await _db.collection('tasks').doc(taskId).update(updateData);
    } catch (e) {
      print('Error updating task status: $e');
      rethrow;
    }
  }

  /// Optional helper: fetch single task from /tasks collection
  Future<TaskModel?> fetchTask(String uid, String taskId) async {
    try {
      final DocumentSnapshot doc = await _db.collection('tasks').doc(taskId).get();
      if (!doc.exists) return null;
      
      final TaskModel task = TaskModel.fromDoc(doc);
      
      // Verify the task is assigned to this employee
      if (!task.assignedEmployees.contains(uid)) {
        return null;
      }
      
      return task;
    } catch (e) {
      print('Error fetching task: $e');
      return null;
    }
  }

  /// Stream today's tasks assigned to the logged-in employee
  /// Filters by: employeeId, assignedDate (today), status (pending or in_progress)
  /// Returns a stream that always emits (never null) - emits empty list if no tasks or on error
  Stream<List<TaskModel>> getTodayTasksStream(String uid) {
    // Validate uid
    if (uid.isEmpty) {
      print('TaskService: ERROR - employeeId is empty for getTodayTasksStream, returning empty stream');
      return Stream.value(<TaskModel>[]);
    }

    // Get today's date in YYYY-MM-DD format
    final String today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    
    print('TaskService: Employee ID: $uid');
    print('TaskService: Today date: $today');
    print('TaskService: Query: collection("tasks").where("employeeId", isEqualTo: "$uid").where("assignedDate", isEqualTo: "$today").where("status", whereIn: ["pending", "in_progress"])');

    try {
      // Use StreamController to ensure stream always emits, even on error
      final StreamController<List<TaskModel>> controller = StreamController<List<TaskModel>>.broadcast();
      
      // Start listening to Firestore
      // Note: Removed orderBy to avoid composite index requirement
      // We'll sort manually in memory after fetching
      final StreamSubscription<QuerySnapshot> subscription = _db
          .collection('tasks')
          .where('employeeId', isEqualTo: uid)
          .where('assignedDate', isEqualTo: today)
          .where('status', whereIn: <String>['pending', 'in_progress'])
          .snapshots()
          .listen(
            (QuerySnapshot snapshot) {
              try {
                print('TaskService: Received today tasks: ${snapshot.docs.length}');
                print('TaskService: Query snapshot metadata: fromCache=${snapshot.metadata.isFromCache}, hasPendingWrites=${snapshot.metadata.hasPendingWrites}');
                
                final List<TaskModel> tasks = snapshot.docs
                    .map((DocumentSnapshot doc) {
                      try {
                        final TaskModel task = TaskModel.fromDoc(doc);
                        print('TaskService: Parsed today task ${doc.id}: ${task.title} (status: ${task.status}, assignedDate: ${task.assignedDate})');
                        return task;
                      } catch (e) {
                        print('TaskService: ERROR parsing today task document ${doc.id}: $e');
                        print('TaskService: Document data: ${doc.data()}');
                        return null;
                      }
                    })
                    .where((TaskModel? task) => task != null)
                    .cast<TaskModel>()
                    .toList();
                
                // Sort manually by createdAt descending (newest first)
                tasks.sort((a, b) {
                  if (a.createdAt == null && b.createdAt == null) return 0;
                  if (a.createdAt == null) return 1;
                  if (b.createdAt == null) return -1;
                  return b.createdAt!.compareTo(a.createdAt!);
                });
                
                print('TaskService: Successfully parsed and sorted ${tasks.length} today tasks');
                controller.add(tasks);
              } catch (e) {
                print('TaskService: ERROR processing today tasks snapshot: $e');
                controller.add(<TaskModel>[]); // Emit empty list on error
              }
            },
            onError: (error, stackTrace) {
              print('TaskService: ERROR in getTodayTasksStream: $error');
              print('TaskService: Stack trace: $stackTrace');
              
              // Handle permission errors
              if (error.toString().contains('permission-denied')) {
                print('TaskService: PERMISSION DENIED - Check Firestore security rules for /tasks collection');
                print('TaskService: Required rule: match /tasks/{taskId} { allow read: if request.auth != null; }');
              } else if (error.toString().contains('index')) {
                print('TaskService: Index error - You may need to create a composite index in Firestore Console');
                print('TaskService: Index fields: employeeId (Ascending), assignedDate (Ascending), status (Ascending), createdAt (Descending)');
              } else {
                print('TaskService: Unknown error: $error');
              }
              
              // Emit empty list on error to keep stream alive
              controller.add(<TaskModel>[]);
            },
          );
      
      // Clean up subscription when stream is closed
      controller.onCancel = () {
        subscription.cancel();
      };
      
      return controller.stream;
    } catch (e) {
      print('TaskService: EXCEPTION creating getTodayTasksStream: $e');
      // Return a stream that emits empty list immediately
      return Stream.value(<TaskModel>[]);
    }
  }

  /// Update task status to "in_progress" and set startedAt timestamp
  /// Updates /tasks/{taskId} document
  Future<void> startTask(String taskId) async {
    try {
      print('TaskService: Starting task $taskId - updating status to in_progress');
      
      final Map<String, dynamic> updateData = <String, dynamic>{
        'status': 'in_progress',
        'startedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      
      await _db.collection('tasks').doc(taskId).update(updateData);
      
      print('TaskService: Successfully updated task $taskId to in_progress');
    } catch (e) {
      print('TaskService: ERROR starting task $taskId: $e');
      rethrow;
    }
  }

  /// Stream of completed tasks count for employee
  /// Queries tasks where employeeId == uid and status == "completed"
  /// Returns a stream that always emits (never null) - emits 0 if no tasks or on error
  Stream<int> getCompletedTasksStream(String uid) {
    // Validate uid
    if (uid.isEmpty) {
      print('TaskService: ERROR - employeeId is empty for getCompletedTasksStream, returning 0');
      return Stream.value(0);
    }

    print('TaskService: Starting completed tasks stream for employeeId: $uid');
    print('TaskService: Query: collection("tasks").where("employeeId", isEqualTo: "$uid").where("status", isEqualTo: "completed")');

    try {
      // Use StreamController to ensure stream always emits, even on error
      final StreamController<int> controller = StreamController<int>.broadcast();
      
      // Start listening to Firestore
      final StreamSubscription<QuerySnapshot> subscription = _db
          .collection('tasks')
          .where('employeeId', isEqualTo: uid)
          .where('status', isEqualTo: 'completed')
          .snapshots()
          .listen(
            (QuerySnapshot snapshot) {
              try {
                final int count = snapshot.docs.length;
                print('TaskService: Received completed tasks count: $count for employeeId: $uid');
                controller.add(count);
              } catch (e) {
                print('TaskService: ERROR processing completed tasks snapshot: $e');
                controller.add(0); // Emit 0 on error
              }
            },
            onError: (error, stackTrace) {
              print('TaskService: ERROR in getCompletedTasksStream: $error');
              print('TaskService: Stack trace: $stackTrace');
              
              // Handle permission errors
              if (error.toString().contains('permission-denied')) {
                print('TaskService: PERMISSION DENIED - Check Firestore security rules for /tasks collection');
              }
              
              // Emit 0 on error to keep stream alive
              controller.add(0);
            },
          );
      
      // Clean up subscription when stream is closed
      controller.onCancel = () {
        subscription.cancel();
      };
      
      return controller.stream;
    } catch (e) {
      print('TaskService: EXCEPTION creating getCompletedTasksStream: $e');
      // Return a stream that emits 0 immediately
      return Stream.value(0);
    }
  }
}

