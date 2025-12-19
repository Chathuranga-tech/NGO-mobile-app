import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/task_service.dart';
import '../services/attendance_service.dart';
import '../services/performance_service.dart';
import '../models/task_model.dart';
// Top-level tokens used by helper widgets in this file
const Color _textPrimary = Color(0xFF111827);
const Color _textSecondary = Color(0xFF6B7280);

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.onNavigate});

  final void Function(String screen) onNavigate;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // Color tokens approximating the CSS variables from the React version
  static const Color _ngoGreen = Color(0xFF16A34A);
  static const Color _ngoBlue = Color(0xFF2563EB);
  static const Color _ngoOrange = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFF111827);
  static const Color _textSecondary = Color(0xFF6B7280);
  static const Color _neutralBg = Color(0xFFF3F4F6);
  static const Color _border = Color(0xFFE5E7EB);

  bool _shareLocation = true;
  final TaskService _taskService = TaskService();
  final AttendanceService _attendanceService = AttendanceService();
  final PerformanceService _performanceService = PerformanceService();

  String get _greeting {
    final int hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 18) return 'Good afternoon';
    return 'Good evening';
  }

  /// Extract initials from full name
  /// Example: "Sarah Anderson" → "SA"
  /// Example: "John" → "J"
  /// Example: "Mary Jane Watson" → "MJ"
  String _getInitials(String fullName) {
    final List<String> words = fullName.trim().split(RegExp(r'\s+'));
    if (words.isEmpty) return 'E';
    
    if (words.length == 1) {
      // Single word: return first letter
      return words[0].isNotEmpty ? words[0][0].toUpperCase() : 'E';
    }
    
    // Multiple words: return first letter of first and last word
    return '${words[0][0].toUpperCase()}${words[words.length - 1][0].toUpperCase()}';
  }

  @override
  Widget build(BuildContext context) {
    final String? userId = FirebaseAuth.instance.currentUser?.uid;
    
    // Show loading if userId is not available yet
    if (userId == null) {
      return Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface,
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            // Header with gradient
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[_ngoGreen, _ngoBlue],
                ),
              ),
              child: Column(
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      GestureDetector(
                        onTap: () => widget.onNavigate('profile'),
                        child: Row(
                          children: <Widget>[
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 2),
                              ),
                              child: CircleAvatar(
                                backgroundColor: Colors.white,
                                child: StreamBuilder<DocumentSnapshot>(
                                  stream: FirebaseFirestore.instance
                                      .collection('employees')
                                      .doc(userId)
                                      .snapshots(),
                                  builder: (BuildContext context, AsyncSnapshot<DocumentSnapshot> snapshot) {
                                    String initials = 'E';
                                    
                                    if (snapshot.hasData && snapshot.data?.exists == true) {
                                      final Map<String, dynamic>? data = snapshot.data?.data() as Map<String, dynamic>?;
                                      final String? fullName = data?['fullName'] ?? data?['name'];
                                      
                                      if (fullName != null && fullName.trim().isNotEmpty) {
                                        initials = _getInitials(fullName);
                                      }
                                    }
                                    
                                    return Text(
                                      initials,
                                      style: const TextStyle(
                                        color: _ngoGreen,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Opacity(
                                  opacity: 0.8,
                                  child: Text(
                                    _greeting,
                                    style: const TextStyle(color: Colors.white, fontSize: 12),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                StreamBuilder<DocumentSnapshot>(
                                  stream: FirebaseFirestore.instance
                                      .collection('employees')
                                      .doc(userId)
                                      .snapshots(),
                                  builder: (BuildContext context, AsyncSnapshot<DocumentSnapshot> snapshot) {
                                    if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
                                      return const Text(
                                        'Loading...',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      );
                                    }

                                    if (!snapshot.hasData || snapshot.data?.exists != true) {
                                      return const Text(
                                        'Employee',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      );
                                    }

                                    final Map<String, dynamic>? data = snapshot.data?.data() as Map<String, dynamic>?;
                                    final String employeeName = data?['fullName'] ?? 
                                                               data?['name'] ?? 
                                                               'Employee';

                                    return Text(
                                      employeeName,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Stack(
                        clipBehavior: Clip.none,
                        children: <Widget>[
                          IconButton(
                            onPressed: () => widget.onNavigate('notifications'),
                            icon: const Icon(Icons.notifications_none, color: Colors.white, size: 26),
                          ),
                          Positioned(
                            right: 6,
                            top: 6,
                            child: Container(
                              width: 18,
                              height: 18,
                              decoration: const BoxDecoration(
                                color: _ngoOrange,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: const Text(
                                '3',
                                style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Quick stats - Real-time Firestore streams
                  Row(
                    children: <Widget>[
                      // Tasks Done - Real-time count of completed tasks
                      Expanded(
                        child: StreamBuilder<int>(
                          stream: _taskService.getCompletedTasksStream(userId),
                          builder: (BuildContext context, AsyncSnapshot<int> snapshot) {
                            final int tasksDone = snapshot.data ?? 0;
                            return _StatCard(
                              icon: Icons.check_circle,
                              label: 'Tasks Done',
                              value: tasksDone.toString(),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Attendance - Real-time attendance percentage
                      Expanded(
                        child: StreamBuilder<double>(
                          stream: _performanceService.streamAttendancePercentage(userId),
                          builder: (BuildContext context, AsyncSnapshot<double> snapshot) {
                            final double attendancePercentage = snapshot.data ?? 0.0;
                            final String attendanceText = '${attendancePercentage.toStringAsFixed(0)}%';
                            return _StatCard(
                              icon: Icons.access_time,
                              label: 'Attendance',
                              value: attendanceText,
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Impact - Real-time monthly impact percentage
                      Expanded(
                        child: StreamBuilder<double>(
                          stream: _performanceService.calculateMonthlyImpactPercentage(userId),
                          builder: (BuildContext context, AsyncSnapshot<double> snapshot) {
                            final double impactPercentage = snapshot.data ?? 0.0;
                            final String impactText = impactPercentage.toStringAsFixed(0);
                            return _StatCard(
                              icon: Icons.trending_up,
                              label: 'Impact Pts',
                              value: impactText,
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Main content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    // Check-in Card
                    _Card(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: <Widget>[
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  const Text(
                                    "Today's Attendance",
                                    style: TextStyle(
                                      color: _textPrimary,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Check-in: 9:05 AM',
                                    style: TextStyle(color: _textSecondary, fontSize: 12),
                                  ),
                                ],
                              ),
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: _ngoGreen.withValues(alpha: 0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: const Center(
                                  child: Icon(Icons.access_time, color: _ngoGreen, size: 24),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 56,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _ngoGreen,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              onPressed: () => widget.onNavigate('attendance'),
                              icon: const Icon(Icons.place, size: 20, color: Colors.white),
                              label: const Text(
                                'Check Out Now',
                                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.only(top: 12),
                            decoration: const BoxDecoration(
                              border: Border(top: BorderSide(color: _border)),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: <Widget>[
                                Row(
                                  children: const <Widget>[
                                    Icon(Icons.place, size: 16, color: _textSecondary),
                                    SizedBox(width: 6),
                                    Text('Live Location Sharing', style: TextStyle(color: _textSecondary, fontSize: 12)),
                                  ],
                                ),
                                Switch(
                                  value: _shareLocation,
                                  onChanged: (bool v) => setState(() => _shareLocation = v),
                                  activeColor: _ngoGreen,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),
                    // Quick Actions
                    const Text(
                      'Quick Actions',
                      style: TextStyle(color: _textPrimary, fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: _InteractiveCard(
                            onTap: () => widget.onNavigate('leave'),
                            leading: Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: _ngoBlue.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Center(
                                child: Icon(Icons.calendar_month, color: _ngoBlue, size: 24),
                              ),
                            ),
                            title: 'Leave Request',
                            subtitle: 'Apply for leave',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _InteractiveCard(
                            onTap: () => widget.onNavigate('field-report'),
                            leading: Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: _ngoOrange.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Center(
                                child: Icon(Icons.check_circle, color: _ngoOrange, size: 24),
                              ),
                            ),
                            title: 'Field Report',
                            subtitle: 'Submit daily report',
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),
                    // Today's Tasks header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        const Text(
                          "Today's Tasks",
                          style: TextStyle(color: _textPrimary, fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        TextButton(
                          onPressed: () => widget.onNavigate('tasks'),
                          child: const Text('View All', style: TextStyle(color: _ngoGreen, fontSize: 13, fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),

                    // Task cards - Real-time Firestore stream
                    StreamBuilder<List<TaskModel>>(
                      stream: _taskService.getTodayTasksStream(userId),
                      builder: (BuildContext context, AsyncSnapshot<List<TaskModel>> snapshot) {
                        // Show loading only while actively waiting for first data
                        if (snapshot.connectionState == ConnectionState.waiting && 
                            !snapshot.hasData && 
                            !snapshot.hasError) {
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: CircularProgressIndicator(),
                            ),
                          );
                        }
                        
                        // Handle errors gracefully
                        if (snapshot.hasError) {
                          print('Dashboard: Error loading today tasks: ${snapshot.error}');
                          return const SizedBox.shrink(); // Hide on error, don't break UI
                        }
                        
                        // Get tasks from stream
                        final List<TaskModel> tasks = snapshot.data ?? <TaskModel>[];
                        
                        // If no tasks, show nothing (or you could show a message)
                        if (tasks.isEmpty) {
                          return const SizedBox.shrink();
                        }
                        
                        // Build task cards from real-time data
                        return Column(
                          children: tasks.asMap().entries.map((MapEntry<int, TaskModel> entry) {
                            final TaskModel task = entry.value;
                            final bool isLast = entry.key == tasks.length - 1;
                            
                            // Determine status color and text
                            final Color statusColor = task.status == 'in_progress' 
                                ? _ngoGreen 
                                : _ngoOrange;
                            final Color iconBgColor = task.status == 'in_progress' 
                                ? _ngoGreen.withValues(alpha: 0.1)
                                : _ngoBlue.withValues(alpha: 0.1);
                            final Color iconColor = task.status == 'in_progress' 
                                ? _ngoGreen 
                                : _ngoBlue;
                            final String statusText = task.status == 'in_progress' 
                                ? 'In Progress' 
                                : 'Pending';
                            
                            // Format due time from deadline if available
                            String dueText = 'Due: Today';
                            if (task.deadline != null) {
                              final DateTime deadlineDate = task.deadline!.toDate();
                              final String timeStr = '${deadlineDate.hour.toString().padLeft(2, '0')}:${deadlineDate.minute.toString().padLeft(2, '0')}';
                              dueText = 'Due: $timeStr';
                            }
                            
                            return Column(
                              children: <Widget>[
                    _Card(
                      padding: const EdgeInsets.all(16),
                                  child: InkWell(
                                    onTap: () {
                                      // When employee taps task card, start the task if status is pending
                                      if (task.status == 'pending') {
                                        _taskService.startTask(task.id).catchError((error) {
                                          print('Dashboard: Error starting task: $error');
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text('Error starting task: $error'),
                                              backgroundColor: Colors.red,
                                            ),
                                          );
                                        });
                                      }
                                    },
                                    borderRadius: BorderRadius.circular(16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                                            color: iconBgColor,
                              borderRadius: BorderRadius.circular(10),
                            ),
                                          child: Center(
                                            child: Icon(Icons.check_circle, color: iconColor, size: 20),
                                          ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                                            children: <Widget>[
                                              Text(
                                                task.title,
                                                style: const TextStyle(
                                                  color: _textPrimary,
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                task.description.isNotEmpty 
                                                    ? task.description 
                                                    : 'No description',
                                                style: const TextStyle(
                                                  color: _textSecondary,
                                                  fontSize: 12,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              const SizedBox(height: 8),
                                              _TaskBadges(
                                                statusColor: statusColor,
                                                statusText: statusText,
                                                dueText: dueText,
                                                statusBg: task.status == 'pending' 
                                                    ? const Color(0xFFFFF7D6) 
                                                    : null,
                                              ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                                ),
                                if (!isLast) const SizedBox(height: 12),
                              ],
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      // Bottom nav is provided by HomeShell; keep this screen free of its own bar
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: <Widget>[
          Icon(icon, color: Colors.white, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Opacity(
            opacity: 0.8,
            child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 11)),
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x1F000000),
            blurRadius: 16,
            offset: Offset(0, 8),
          ),
        ],
      ),
      padding: padding ?? const EdgeInsets.all(16),
      child: child,
    );
  }
}

class _InteractiveCard extends StatelessWidget {
  const _InteractiveCard({required this.onTap, required this.leading, required this.title, required this.subtitle});

  final VoidCallback onTap;
  final Widget leading;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            leading,
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(color: _textPrimary, fontSize: 14, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(subtitle, style: const TextStyle(color: _textSecondary, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class _TaskBadges extends StatelessWidget {
  const _TaskBadges({
    this.statusBg,
    required this.statusColor,
    required this.statusText,
    required this.dueText,
  });

  final Color? statusBg;
  final Color statusColor;
  final String statusText;
  final String dueText;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: (statusBg ?? statusColor.withValues(alpha: 0.1)),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            statusText,
            style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(width: 8),
        Text(dueText, style: const TextStyle(color: _textSecondary, fontSize: 12)),
      ],
    );
  }
}


