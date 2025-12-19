import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/task_service.dart';
import '../models/task_model.dart';
// Top-level tokens used by helper widgets in this file
const Color _ngoGreen = Color(0xFF16A34A);
const Color _ngoBlue = Color(0xFF2563EB);
const Color _ngoOrange = Color(0xFFF59E0B);
const Color _textPrimary = Color(0xFF111827);
const Color _textSecondary = Color(0xFF6B7280);
const Color _neutralBg = Color(0xFFF3F4F6);
const Color _border = Color(0xFFE5E7EB);

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key, required this.onNavigate});

  final void Function(String screen) onNavigate;

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  static const Color _ngoGreen = Color(0xFF16A34A);
  static const Color _ngoBlue = Color(0xFF2563EB);
  static const Color _ngoOrange = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFF111827);
  static const Color _textSecondary = Color(0xFF6B7280);
  static const Color _neutralBg = Color(0xFFF3F4F6);
  static const Color _border = Color(0xFFE5E7EB);

  int? _selectedTaskId;
  bool _showCompletionModal = false;
  String _activeFilter = 'all'; // all | in-progress | pending | completed

  final TaskService _taskService = TaskService();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  // Cache the stream to avoid multiple Firestore listeners (fixes "Unexpected state" error)
  Stream<List<TaskModel>>? _tasksStream;
  String? _cachedUid;

  /// Convert TaskModel to _Task for UI compatibility
  _Task _convertToUITask(TaskModel taskModel) {
    // Map status string to enum
    _TaskStatus status;
    switch (taskModel.status) {
      case 'completed':
        status = _TaskStatus.completed;
        break;
      case 'in_progress':
        status = _TaskStatus.inProgress;
        break;
      case 'pending':
      default:
        status = _TaskStatus.pending;
        break;
    }

    // Calculate progress based on status
    int progress = 0;
    if (status == _TaskStatus.completed) {
      progress = 100;
    } else if (status == _TaskStatus.inProgress) {
      progress = 50; // Default progress for in-progress
    }

    // Use task ID as int (hashCode) for compatibility with existing UI
    // Use projectId if available, otherwise use document id
    final String taskId = taskModel.projectId.isNotEmpty ? taskModel.projectId : taskModel.id;
    int taskIdInt;
    try {
      taskIdInt = int.parse(taskId);
    } catch (e) {
      taskIdInt = taskId.hashCode;
    }

    // Format deadline date if available
    String dueDate = 'No deadline';
    if (taskModel.deadline != null) {
      final DateTime deadlineDate = taskModel.deadline!.toDate();
      dueDate = '${deadlineDate.day}/${deadlineDate.month}/${deadlineDate.year}';
    }

    return _Task(
      id: taskIdInt,
      title: taskModel.title,
      location: 'Field Location', // Default or fetch from Firestore if available
      supervisor: taskModel.assignedBy ?? 'Supervisor', // Use assignedBy if available
      dueDate: dueDate,
      status: status,
      description: taskModel.description,
      progress: progress,
    );
  }

  /// Start task - change status to in_progress
  Future<void> _startTask(String taskId) async {
    final String? uid = _auth.currentUser?.uid;
    if (uid == null) return;
    
    try {
      await _taskService.updateProjectStatus(uid, taskId, 'in_progress');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Task started')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to start task: ${e.toString()}')),
        );
      }
    }
  }

  /// Complete task - change status to completed
  Future<void> _completeTask(String taskId) async {
    final String? uid = _auth.currentUser?.uid;
    if (uid == null) return;
    
    try {
      await _taskService.updateProjectStatus(uid, taskId, 'completed');
      if (mounted) {
        setState(() {
          _showCompletionModal = false;
          _selectedTaskId = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Task marked as completed')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to complete task: ${e.toString()}')),
        );
      }
    }
  }

  void _handleMarkCompleteContinue() {
    if (_selectedTaskId != null) {
      // Find the task model ID from the selected task
      // We need to get it from the stream data
      // For now, we'll handle it in the button press
    }
    setState(() => _showCompletionModal = false);
    widget.onNavigate('photo-proof');
  }

  @override
  Widget build(BuildContext context) {
    // Ensure employeeId = FirebaseAuth.instance.currentUser!.uid
    final String? uid = _auth.currentUser?.uid;
    
    // CRITICAL: employeeId MUST load BEFORE StreamBuilder runs
    if (uid == null) {
      print('Tasks Screen: ERROR - User not logged in, employeeId is null');
      return Scaffold(
        body: Center(
          child: Text('Please log in to view tasks', style: TextStyle(color: _textSecondary)),
        ),
      );
    }

    print('Tasks Screen: Employee ID: $uid');
    print('Tasks Screen: Employee ID loaded, creating stream...');

    // Create stream once per uid and reuse it (prevents multiple Firestore listeners)
    // This fixes the "FIRESTORE INTERNAL ASSERTION FAILED: Unexpected state" error
    // Use getEmployeeTasks() which queries by employeeId field (matches React Admin pattern)
    if (_tasksStream == null || _cachedUid != uid) {
      print('Tasks Screen: Creating new stream for employeeId: $uid');
      _tasksStream = _taskService.getEmployeeTasks(uid);
      _cachedUid = uid;
    } else {
      print('Tasks Screen: Reusing existing stream for employeeId: $uid');
    }

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: Stack(
        children: <Widget>[
          SafeArea(
            child: Column(
              children: <Widget>[
                // Header
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text('My Tasks', style: TextStyle(color: _textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      StreamBuilder<List<TaskModel>>(
                        stream: _tasksStream,
                        builder: (BuildContext context, AsyncSnapshot<List<TaskModel>> snapshot) {
                          // Always use data if available, even if connection is waiting (for real-time updates)
                          final List<TaskModel> tasks = snapshot.data ?? <TaskModel>[];
                          final int activeCount = tasks
                              .where((TaskModel t) => t.status != 'completed')
                              .length;
                          // Only show loading if we truly have no data yet
                          if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData && !snapshot.hasError) {
                            return const Text('Loading...', style: TextStyle(color: _textSecondary, fontSize: 12));
                          }
                          return Text('$activeCount active tasks', style: const TextStyle(color: _textSecondary, fontSize: 12));
                        },
                      ),
                    ],
                  ),
                ),

                // Filter tabs (UI only)
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: <Widget>[
                        _Chip(
                          label: 'All Tasks',
                          active: _activeFilter == 'all',
                          onTap: () => setState(() => _activeFilter = 'all'),
                        ),
                        const SizedBox(width: 8),
                        _Chip(
                          label: 'In Progress',
                          active: _activeFilter == 'in-progress',
                          onTap: () => setState(() => _activeFilter = 'in-progress'),
                        ),
                        const SizedBox(width: 8),
                        _Chip(
                          label: 'Pending',
                          active: _activeFilter == 'pending',
                          onTap: () => setState(() => _activeFilter = 'pending'),
                        ),
                        const SizedBox(width: 8),
                        _Chip(
                          label: 'Completed',
                          active: _activeFilter == 'completed',
                          onTap: () => setState(() => _activeFilter = 'completed'),
                        ),
                      ],
                    ),
                  ),
                ),

                // Task list
                Expanded(
                  child: StreamBuilder<List<TaskModel>>(
                    stream: _tasksStream,
                    builder: (BuildContext context, AsyncSnapshot<List<TaskModel>> snapshot) {
                      // Handle connectionState, hasError, hasData properly
                      print('Tasks StreamBuilder: connectionState=${snapshot.connectionState}, hasData=${snapshot.hasData}, hasError=${snapshot.hasError}');
                      
                      // Show loading only while actively waiting for first data
                      // Once we have data (even if empty), don't show loading
                      if (snapshot.connectionState == ConnectionState.waiting && 
                          !snapshot.hasData && 
                          !snapshot.hasError) {
                        print('Tasks StreamBuilder: Waiting for initial data...');
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: CircularProgressIndicator(),
                          ),
                        );
                      }
                      
                      // Handle errors gracefully - show empty state instead of error
                      if (snapshot.hasError) {
                        print('Tasks StreamBuilder ERROR: ${snapshot.error}');
                        // Return empty state instead of error to allow app to continue
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Text(
                                  'Error loading tasks',
                                  style: TextStyle(color: _textSecondary),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Check console for details',
                                  style: TextStyle(color: _textSecondary, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        );
                      }
                      
                      // Use empty list if no data - stream always emits a list (never null)
                      final List<TaskModel> taskModels = snapshot.data ?? <TaskModel>[];
                      print('Tasks StreamBuilder: Received tasks: ${taskModels.length}');
                      print('Tasks StreamBuilder: Displaying ${taskModels.length} tasks');

                      final List<_Task> uiTasks = taskModels.map(_convertToUITask).toList();
                      final List<_Task> filteredTasks = _applyFilter(uiTasks, _activeFilter);

                      if (filteredTasks.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              'No tasks found',
                              style: TextStyle(color: _textSecondary),
                            ),
                          ),
                        );
                      }

                      return ListView.separated(
                        padding: const EdgeInsets.all(24),
                        itemCount: filteredTasks.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (final BuildContext context, final int index) {
                          final _Task task = filteredTasks[index];
                          // Find the original TaskModel for status updates
                          final TaskModel taskModel = taskModels.firstWhere(
                            (TaskModel tm) {
                              int taskIdInt;
                              try {
                                taskIdInt = int.parse(tm.id);
                              } catch (e) {
                                taskIdInt = tm.id.hashCode;
                              }
                              return taskIdInt == task.id;
                            },
                            orElse: () => taskModels.first,
                          );

                          return _Card(
                            child: InkWell(
                              onTap: () => setState(() => _selectedTaskId = task.id),
                              borderRadius: BorderRadius.circular(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: <Widget>[
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: <Widget>[
                                      _StatusIcon(status: task.status),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: <Widget>[
                                            Text(task.title, style: const TextStyle(color: _textPrimary, fontSize: 14, fontWeight: FontWeight.w700)),
                                            const SizedBox(height: 6),
                                            Row(
                                              children: const <Widget>[
                                                Icon(Icons.place, size: 14, color: _textSecondary),
                                                SizedBox(width: 4),
                                                // The location will be below as separate Text to avoid overflow
                                              ],
                                            ),
                                            Text(task.location, style: const TextStyle(color: _textSecondary, fontSize: 12)),
                                            const SizedBox(height: 8),
                                            Row(
                                              children: <Widget>[
                                                _StatusBadge(status: task.status),
                                                const SizedBox(width: 8),
                                                Text('Due: ${task.dueDate}', style: const TextStyle(color: _textSecondary, fontSize: 12)),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (task.status == _TaskStatus.inProgress) ...<Widget>[
                                    const SizedBox(height: 12),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: <Widget>[
                                        const Text('Progress', style: TextStyle(color: _textSecondary, fontSize: 12)),
                                        Text('${task.progress}%', style: const TextStyle(color: _textPrimary, fontSize: 12)),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: LinearProgressIndicator(
                                        minHeight: 8,
                                        value: (task.progress.clamp(0, 100)) / 100,
                                        backgroundColor: const Color(0xFFE5E7EB),
                                        valueColor: const AlwaysStoppedAnimation<Color>(_ngoBlue),
                                      ),
                                    ),
                                  ],
                                  // Start Task button for pending tasks
                                  if (task.status == _TaskStatus.pending) ...<Widget>[
                                    const SizedBox(height: 12),
                                    SizedBox(
                                      width: double.infinity,
                                      child: OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(
                                          side: const BorderSide(width: 2, color: _ngoBlue),
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                        ),
                                        onPressed: () => _startTask(taskModel.id),
                                        icon: const Icon(Icons.play_arrow, color: _ngoBlue),
                                        label: const Text('Start Task', style: TextStyle(color: _ngoBlue, fontWeight: FontWeight.w600)),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          // Task detail bottom sheet (overlay)
          if (_selectedTaskId != null)
            Positioned.fill(
              child: GestureDetector(
                onTap: () => setState(() => _selectedTaskId = null),
                child: Container(
                  color: Colors.black.withValues(alpha: 0.4),
                  alignment: Alignment.bottomCenter,
                  child: GestureDetector(
                    onTap: () {},
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24)),
                        boxShadow: <BoxShadow>[BoxShadow(color: Color(0x33000000), blurRadius: 24, offset: Offset(0, -12))],
                      ),
                      constraints: const BoxConstraints(maxHeight: 560),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Container(
                            decoration: BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: _border))),
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: <Widget>[
                                const Text('Task Details', style: TextStyle(color: _textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
                                IconButton(onPressed: () => setState(() => _selectedTaskId = null), icon: const Icon(Icons.close, color: _textSecondary)),
                              ],
                            ),
                          ),
                          Expanded(
                            child: StreamBuilder<List<TaskModel>>(
                              stream: _tasksStream,
                              builder: (BuildContext context, AsyncSnapshot<List<TaskModel>> snapshot) {
                                if (snapshot.connectionState == ConnectionState.waiting && 
                                    !snapshot.hasData && 
                                    !snapshot.hasError) {
                                  return const Center(child: CircularProgressIndicator());
                                }

                                final List<TaskModel> taskModels = snapshot.data ?? <TaskModel>[];
                                final List<_Task> uiTasks = taskModels.map(_convertToUITask).toList();
                                final _Task selectedTask = uiTasks.firstWhere(
                                  (final _Task t) => t.id == _selectedTaskId,
                                  orElse: () => uiTasks.first,
                                );

                                // Find the original TaskModel
                                final TaskModel taskModel = taskModels.firstWhere(
                                  (TaskModel tm) {
                                    int taskIdInt;
                                    try {
                                      taskIdInt = int.parse(tm.id);
                                    } catch (e) {
                                      taskIdInt = tm.id.hashCode;
                                    }
                                    return taskIdInt == selectedTask.id;
                                  },
                                  orElse: () => taskModels.first,
                                );

                                return SingleChildScrollView(
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(selectedTask.title, style: const TextStyle(color: _textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
                                      const SizedBox(height: 16),
                                      _DetailRow(icon: Icons.place, label: 'Location', value: selectedTask.location),
                                      const SizedBox(height: 12),
                                      _DetailRow(icon: Icons.person, label: 'Supervisor', value: selectedTask.supervisor),
                                      const SizedBox(height: 12),
                                      _DetailRow(icon: Icons.calendar_today, label: 'Due Date', value: selectedTask.dueDate),
                                      const SizedBox(height: 16),
                                      const Text('Description', style: TextStyle(color: _textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
                                      const SizedBox(height: 8),
                                      Text(selectedTask.description, style: const TextStyle(color: _textSecondary, fontSize: 13, height: 1.4)),
                                      const SizedBox(height: 16),
                                      if (selectedTask.status == _TaskStatus.pending)
                                        SizedBox(
                                          height: 56,
                                          width: double.infinity,
                                          child: ElevatedButton.icon(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: _ngoBlue,
                                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                            ),
                                            onPressed: () => _startTask(taskModel.id),
                                            icon: const Icon(Icons.play_arrow, color: Colors.white),
                                            label: const Text('Start Task', style: TextStyle(fontWeight: FontWeight.w600)),
                                          ),
                                        ),
                                      if (selectedTask.status == _TaskStatus.inProgress)
                                        SizedBox(
                                          height: 56,
                                          width: double.infinity,
                                          child: ElevatedButton.icon(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: _ngoGreen,
                                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                            ),
                                            onPressed: () => _completeTask(taskModel.id),
                                            icon: const Icon(Icons.check, color: Colors.white),
                                            label: const Text('Mark as Complete', style: TextStyle(fontWeight: FontWeight.w600)),
                                          ),
                                        ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

          // Completion confirmation modal
          if (_showCompletionModal)
            Positioned.fill(
              child: GestureDetector(
                onTap: () => setState(() => _showCompletionModal = false),
                child: Container(
                  color: Colors.black.withValues(alpha: 0.4),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.all(24),
                  child: GestureDetector(
                    onTap: () {},
                    child: _Card(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(color: _ngoGreen.withValues(alpha: 0.1), shape: BoxShape.circle),
                            alignment: Alignment.center,
                            child: const Icon(Icons.camera_alt, color: _ngoGreen, size: 28),
                          ),
                          const SizedBox(height: 12),
                          const Text('Add Photo Proof', style: TextStyle(color: _textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          const Text('Upload photos to document task completion with GPS and timestamp', textAlign: TextAlign.center, style: TextStyle(color: _textSecondary, fontSize: 13)),
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 48,
                            width: double.infinity,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _ngoGreen,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              onPressed: _handleMarkCompleteContinue,
                              child: const Text('Continue', style: TextStyle(fontWeight: FontWeight.w600)),
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 48,
                            width: double.infinity,
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(width: 2, color: _border),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              onPressed: () => setState(() => _showCompletionModal = false),
                              child: const Text('Cancel', style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w600)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

List<_Task> _applyFilter(final List<_Task> tasks, final String filter) {
  switch (filter) {
    case 'in-progress':
      return tasks.where((final _Task t) => t.status == _TaskStatus.inProgress).toList();
    case 'pending':
      return tasks.where((final _Task t) => t.status == _TaskStatus.pending).toList();
    case 'completed':
      return tasks.where((final _Task t) => t.status == _TaskStatus.completed).toList();
    case 'all':
    default:
      return tasks;
  }
}

enum _TaskStatus { completed, inProgress, pending }

class _Task {
  const _Task({
    required this.id,
    required this.title,
    required this.location,
    required this.supervisor,
    required this.dueDate,
    required this.status,
    required this.description,
    required this.progress,
  });

  final int id;
  final String title;
  final String location;
  final String supervisor;
  final String dueDate;
  final _TaskStatus status;
  final String description;
  final int progress;
}

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const <BoxShadow>[BoxShadow(color: Color(0x1F000000), blurRadius: 16, offset: Offset(0, 8))],
      ),
      padding: const EdgeInsets.all(16),
      child: child,
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, this.active = false, this.onTap});
  final String label;
  final bool active;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: active ? _ngoGreen : Colors.white,
          borderRadius: BorderRadius.circular(10),
          boxShadow: const <BoxShadow>[BoxShadow(color: Color(0x0F000000), blurRadius: 8, offset: Offset(0, 4))],
        ),
        child: Text(label, style: TextStyle(color: active ? Colors.white : _textSecondary, fontSize: 13, fontWeight: FontWeight.w600)),
      ),
    );
  }
}

class _StatusIcon extends StatelessWidget {
  const _StatusIcon({required this.status});
  final _TaskStatus status;
  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    switch (status) {
      case _TaskStatus.completed:
        bg = _ngoGreen.withValues(alpha: 0.12);
        fg = _ngoGreen;
        break;
      case _TaskStatus.inProgress:
        bg = _ngoBlue.withValues(alpha: 0.12);
        fg = _ngoBlue;
        break;
      case _TaskStatus.pending:
        bg = const Color(0xFFFFF7D6);
        fg = const Color(0xFFA16207);
        break;
    }
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
      alignment: Alignment.center,
      child: Icon(Icons.check_circle, color: fg, size: 20),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});
  final _TaskStatus status;
  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    String text;
    switch (status) {
      case _TaskStatus.completed:
        bg = _ngoGreen.withValues(alpha: 0.12);
        fg = _ngoGreen;
        text = 'Completed';
        break;
      case _TaskStatus.inProgress:
        bg = _ngoBlue.withValues(alpha: 0.12);
        fg = _ngoBlue;
        text = 'In Progress';
        break;
      case _TaskStatus.pending:
        bg = const Color(0xFFFFF7D6);
        fg = const Color(0xFFA16207);
        text = 'Pending';
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Text(text, style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700)),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, size: 18, color: _textSecondary),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(label, style: const TextStyle(color: _textSecondary, fontSize: 12)),
            const SizedBox(height: 2),
            Text(value, style: const TextStyle(color: _textPrimary, fontSize: 14)),
          ],
        ),
      ],
    );
  }
}


