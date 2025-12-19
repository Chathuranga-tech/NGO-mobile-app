import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/notification_service.dart';
import '../services/employee_service.dart';
import '../models/notification_model.dart';
import 'ProjectDetailScreen.dart';
// Top-level tokens used by helper widgets in this file
const Color _ngoGreen = Color(0xFF16A34A);
const Color _ngoBlue = Color(0xFF2563EB);
const Color _ngoOrange = Color(0xFFF59E0B);
const Color _ngoError = Color(0xFFB91C1C);
const Color _textPrimary = Color(0xFF111827);
const Color _textSecondary = Color(0xFF6B7280);
const Color _neutralBg = Color(0xFFF3F4F6);
const Color _border = Color(0xFFE5E7EB);

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  // Tokens approximating your CSS variables
  static const Color _ngoGreen = Color(0xFF16A34A);
  static const Color _ngoBlue = Color(0xFF2563EB);
  static const Color _ngoOrange = Color(0xFFF59E0B);
  static const Color _ngoError = Color(0xFFB91C1C);
  static const Color _textPrimary = Color(0xFF111827);
  static const Color _textSecondary = Color(0xFF6B7280);
  static const Color _neutralBg = Color(0xFFF3F4F6);
  static const Color _border = Color(0xFFE5E7EB);

  String _activeTab = 'all';
  final NotificationService _notificationService = NotificationService();
  final EmployeeService _employeeService = EmployeeService();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Helper function to convert NotificationModel to _NotificationItem
  _NotificationItem _convertToUIItem(NotificationModel model) {
    // Map category to NotificationType
    NotificationType type;
    switch (model.category) {
      case 'task':
        type = NotificationType.task;
        break;
      case 'attendance':
        type = NotificationType.attendance;
        break;
      case 'announcement':
        type = NotificationType.announcement;
        break;
      default:
        type = NotificationType.fieldUpdate;
    }

    // Determine priority (you can add priority field to NotificationModel if needed)
    NotificationPriority priority = NotificationPriority.info;

    // Determine color based on category
    Color color;
    switch (model.category) {
      case 'task':
        color = _ngoGreen;
        break;
      case 'attendance':
        color = _ngoBlue;
        break;
      case 'announcement':
        color = _ngoOrange;
        break;
      default:
        color = _ngoBlue;
    }

    // Format timestamp
    final DateTime now = DateTime.now();
    final DateTime notificationTime = model.timestamp.toDate();
    final Duration difference = now.difference(notificationTime);
    String timestamp;
    if (difference.inMinutes < 1) {
      timestamp = 'Just now';
    } else if (difference.inMinutes < 60) {
      timestamp = '${difference.inMinutes} min ago';
    } else if (difference.inHours < 24) {
      timestamp = '${difference.inHours} hour${difference.inHours > 1 ? 's' : ''} ago';
    } else {
      timestamp = '${difference.inDays} day${difference.inDays > 1 ? 's' : ''} ago';
    }

    return _NotificationItem(
      id: model.id,
      type: type,
      priority: priority,
      title: model.title,
      message: model.message,
      timestamp: timestamp,
      isRead: model.isRead,
      color: color,
      projectId: model.projectId,
    );
  }

  // Handle notification tap
  void _handleNotificationTap(_NotificationItem item) async {
    // Mark as read
    if (!item.isRead) {
      await _notificationService.markAsRead(item.id);
    }

    // If it's a task notification, navigate to project details
    if (item.type == NotificationType.task && item.projectId != null) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ProjectDetailScreen(projectId: item.projectId!),
        ),
      );
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            // Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
              decoration: const BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: <Color>[_ngoGreen, _ngoBlue]),
              ),
              child: Column(
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          IconButton(
                            onPressed: widget.onBack,
                            icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
                          ),
                          const SizedBox(width: 8),
                          const Text('Notifications', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                        ],
                      ),
                      Row(
                        children: <Widget>[
                          Builder(
                            builder: (context) {
                              final String? uid = _auth.currentUser?.uid;
                              if (uid == null) {
                                return const Icon(Icons.notifications_none, color: Colors.white, size: 26);
                              }
                              return StreamBuilder<int>(
                                stream: _notificationService.streamUnreadCount(uid),
                                builder: (context, unreadSnapshot) {
                                  final int unreadCount = unreadSnapshot.data ?? 0;
                                  return Stack(
                                    clipBehavior: Clip.none,
                                    children: <Widget>[
                                      const Icon(Icons.notifications_none, color: Colors.white, size: 26),
                                      if (unreadCount > 0)
                                        Positioned(
                                          right: -2,
                                          top: -2,
                                          child: Container(
                                            width: 18,
                                            height: 18,
                                            decoration: const BoxDecoration(color: _ngoOrange, shape: BoxShape.circle),
                                            alignment: Alignment.center,
                                            child: Text('$unreadCount', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                                          ),
                                        ),
                                    ],
                                  );
                                },
                              );
                            },
                          ),
                          const SizedBox(width: 8),
                          TextButton.icon(
                            onPressed: () async {
                              final String? uid = _auth.currentUser?.uid;
                              if (uid != null) {
                                await _notificationService.markAllAsRead(uid);
                              }
                            },
                            style: TextButton.styleFrom(foregroundColor: Colors.white),
                            icon: const Icon(Icons.done_all, color: Colors.white),
                            label: const Text(''),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Builder(
                    builder: (context) {
                      final String? uid = _auth.currentUser?.uid;
                      if (uid == null) {
                        return const SizedBox();
                      }
                      return StreamBuilder<int>(
                        stream: _notificationService.streamUnreadCount(uid),
                        builder: (context, unreadSnapshot) {
                          final int unreadCount = unreadSnapshot.data ?? 0;
                          if (unreadCount > 0) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.white30), foregroundColor: Colors.white),
                                onPressed: () async {
                                  await _notificationService.markAllAsRead(uid);
                                },
                                child: Text('Mark all as read ($unreadCount)'),
                              ),
                            );
                          }
                          return const SizedBox();
                        },
                      );
                    },
                  ),
                ],
              ),
            ),

            // Filter chips
            SizedBox(
              height: 56,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                scrollDirection: Axis.horizontal,
                children: <Widget>[
                  _ChipButton(label: 'All', active: _activeTab == 'all', onTap: () => setState(() => _activeTab = 'all')),
                  _ChipButton(label: 'Tasks', active: _activeTab == 'tasks', onTap: () => setState(() => _activeTab = 'tasks')),
                  _ChipButton(label: 'Attendance', active: _activeTab == 'attendance', onTap: () => setState(() => _activeTab = 'attendance')),
                  _ChipButton(label: 'Announcements', active: _activeTab == 'announcements', onTap: () => setState(() => _activeTab = 'announcements')),
                  _ChipButton(label: 'Field Updates', active: _activeTab == 'field-updates', onTap: () => setState(() => _activeTab = 'field-updates')),
   
                ],
              ),
            ),

            // List
            Expanded(
              child: Builder(
                builder: (context) {
                  final String? uid = _auth.currentUser?.uid;
                  if (uid == null) {
                    return Center(
                      child: _Card(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: const <Widget>[
                            Icon(Icons.error_outline, size: 48, color: _textSecondary),
                            SizedBox(height: 8),
                            Text('Not logged in', style: TextStyle(color: _textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
                            SizedBox(height: 4),
                            Text('Please log in to view notifications', style: TextStyle(color: _textSecondary, fontSize: 13)),
                          ],
                        ),
                      ),
                    );
                  }

                  // Stream notifications based on active tab
                  Stream<List<NotificationModel>> notificationStream;
                  if (_activeTab == 'tasks') {
                    notificationStream = _notificationService.streamNotificationsByCategory(uid, 'task');
                  } else if (_activeTab == 'attendance') {
                    notificationStream = _notificationService.streamNotificationsByCategory(uid, 'attendance');
                  } else if (_activeTab == 'announcements') {
                    notificationStream = _notificationService.streamNotificationsByCategory(uid, 'announcement');
                  } else {
                    notificationStream = _notificationService.streamNotifications(uid);
                  }

                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: StreamBuilder<List<NotificationModel>>(
                      stream: notificationStream,
                      builder: (context, snapshot) {
                        // Show loading only on first connection attempt
                        if (snapshot.connectionState == ConnectionState.waiting && 
                            !snapshot.hasData && 
                            !snapshot.hasError) {
                          return const Center(child: CircularProgressIndicator());
                        }

                        // Handle errors - show empty state instead of error to prevent blocking
                        if (snapshot.hasError) {
                          // Return empty state instead of error to allow app to continue
                          return Center(
                            child: _Card(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: const <Widget>[
                                  Icon(Icons.notifications_none, size: 48, color: _textSecondary),
                                  SizedBox(height: 8),
                                  Text('No notifications', style: TextStyle(color: _textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
                                  SizedBox(height: 4),
                                  Text("You're all caught up! No new notifications in this category.", style: TextStyle(color: _textSecondary, fontSize: 13)),
                                ],
                              ),
                            ),
                          );
                        }

                        // Show empty state if no data
                        if (!snapshot.hasData || snapshot.data == null || snapshot.data!.isEmpty) {
                          return Center(
                            child: _Card(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: const <Widget>[
                                  Icon(Icons.notifications_none, size: 48, color: _textSecondary),
                                  SizedBox(height: 8),
                                  Text('No notifications', style: TextStyle(color: _textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
                                  SizedBox(height: 4),
                                  Text("You're all caught up! No new notifications in this category.", style: TextStyle(color: _textSecondary, fontSize: 13)),
                                ],
                              ),
                            ),
                          );
                        }

                        final List<NotificationModel> notifications = snapshot.data!;
                        final List<_NotificationItem> uiItems = notifications.map(_convertToUIItem).toList();

                        return ListView.separated(
                          padding: const EdgeInsets.only(bottom: 24),
                          itemBuilder: (final BuildContext context, final int index) {
                            final _NotificationItem n = uiItems[index];
                            if (_activeTab == 'event-alerts') {
                              return _EventTimelineTile(item: n, onTap: () => _handleNotificationTap(n));
                            }
                            if (_activeTab == 'priority') {
                              return _PriorityTile(item: n, onTap: () => _handleNotificationTap(n));
                            }
                            if (_activeTab == 'visual-media' && n.imageUrl != null) {
                              return _MediaTile(item: n, onTap: () => _handleNotificationTap(n));
                            }
                            return _StandardTile(item: n, onTap: () => _handleNotificationTap(n));
                          },
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemCount: uiItems.length,
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Data model
enum NotificationPriority { urgent, important, info }
enum NotificationType { task, attendance, announcement, fieldUpdate, eventAlert, visualMedia }

class _NotificationItem {
  const _NotificationItem({
    required this.id,
    required this.type,
    required this.priority,
    required this.title,
    required this.message,
    required this.timestamp,
    required this.isRead,
    required this.color,
    this.imageUrl,
    this.location,
    this.projectId,
  });

  final String id;
  final NotificationType type;
  final NotificationPriority priority;
  final String title;
  final String message;
  final String timestamp;
  final bool isRead;
  final Color color;
  final String? imageUrl;
  final String? location;
  final String? projectId; // Added for task navigation

  _NotificationItem copyWith({bool? isRead}) => _NotificationItem(
        id: id,
        type: type,
        priority: priority,
        title: title,
        message: message,
        timestamp: timestamp,
        isRead: isRead ?? this.isRead,
        color: color,
        imageUrl: imageUrl,
        location: location,
        projectId: projectId,
      );
}

// UI Tiles
class _StandardTile extends StatelessWidget {
  const _StandardTile({required this.item, required this.onTap});
  final _NotificationItem item;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return _Card(
      bg: !item.isRead ? const Color(0x1A2563EB) : null,
      child: InkWell(
        onTap: onTap,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: item.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
              alignment: Alignment.center,
              child: Icon(_iconFor(item.type), color: item.color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(child: Text(item.title, style: TextStyle(color: _textPrimary, fontSize: 14, fontWeight: item.isRead ? FontWeight.w600 : FontWeight.w700))),
                      const SizedBox(width: 8),
                      Text(item.timestamp, style: const TextStyle(color: _textSecondary, fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(item.message, style: const TextStyle(color: _textSecondary, fontSize: 13)),
                  if (item.location != null) ...<Widget>[
                    const SizedBox(height: 8),
                    Row(
                      children: <Widget>[
                        const Icon(Icons.place, size: 14, color: _textSecondary),
                        const SizedBox(width: 4),
                        Text(item.location!, style: const TextStyle(color: _textSecondary, fontSize: 12)),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (!item.isRead) ...<Widget>[
              const SizedBox(width: 8),
              Container(width: 8, height: 8, decoration: const BoxDecoration(color: _ngoBlue, shape: BoxShape.circle)),
            ],
          ],
        ),
      ),
    );
  }
}

class _PriorityTile extends StatelessWidget {
  const _PriorityTile({required this.item, required this.onTap});
  final _NotificationItem item;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final Color band = _priorityColor(item.priority);
    return _Card(
      bg: !item.isRead ? const Color(0x1A2563EB) : null,
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Row(
          children: <Widget>[
            Container(width: 4, height: 100, color: band),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(color: band.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
                          child: Text(_priorityLabel(item.priority), style: TextStyle(color: band, fontSize: 12, fontWeight: FontWeight.w700)),
                        ),
                        Text(item.timestamp, style: const TextStyle(color: _textSecondary, fontSize: 12)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(item.title, style: TextStyle(color: _textPrimary, fontSize: 14, fontWeight: item.isRead ? FontWeight.w600 : FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(item.message, style: const TextStyle(color: _textSecondary, fontSize: 13)),
                  ],
                ),
              ),
            ),
            if (!item.isRead) Container(width: 8, height: 8, margin: const EdgeInsets.only(right: 12), decoration: const BoxDecoration(color: _ngoBlue, shape: BoxShape.circle)),
          ],
        ),
      ),
    );
  }
}

class _MediaTile extends StatelessWidget {
  const _MediaTile({required this.item, required this.onTap});
  final _NotificationItem item;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return _Card(
      bg: !item.isRead ? const Color(0x1A2563EB) : null,
      child: InkWell(
        onTap: onTap,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                item.imageUrl ?? '',
                width: 64,
                height: 64,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(width: 64, height: 64, color: Colors.grey[300], alignment: Alignment.center, child: const Icon(Icons.broken_image, color: _textSecondary)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Expanded(child: Text(item.title, style: TextStyle(color: _textPrimary, fontSize: 14, fontWeight: item.isRead ? FontWeight.w600 : FontWeight.w700), overflow: TextOverflow.ellipsis)),
                      const SizedBox(width: 8),
                      Text(item.timestamp, style: const TextStyle(color: _textSecondary, fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(item.message, style: const TextStyle(color: _textSecondary, fontSize: 13)),
                ],
              ),
            ),
            if (!item.isRead) Container(width: 8, height: 8, decoration: const BoxDecoration(color: _ngoBlue, shape: BoxShape.circle)),
          ],
        ),
      ),
    );
  }
}

class _EventTimelineTile extends StatelessWidget {
  const _EventTimelineTile({required this.item, required this.onTap});
  final _NotificationItem item;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        Positioned(
          left: 12,
          top: 0,
          bottom: 0,
          child: Container(width: 1, color: Colors.grey[300]),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 0, right: 0, bottom: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 24,
                alignment: Alignment.topCenter,
                child: Container(width: 12, height: 12, decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: item.color, width: 2))),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Card(
                  bg: !item.isRead ? const Color(0x1A2563EB) : null,
                  child: InkWell(
                    onTap: onTap,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(color: item.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                          alignment: Alignment.center,
                          child: Icon(_iconFor(item.type), color: item.color, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Expanded(child: Text(item.title, style: TextStyle(color: _textPrimary, fontSize: 14, fontWeight: item.isRead ? FontWeight.w600 : FontWeight.w700))),
                                  const SizedBox(width: 8),
                                  Text(item.timestamp, style: const TextStyle(color: _textSecondary, fontSize: 12)),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(item.message, style: const TextStyle(color: _textSecondary, fontSize: 13)),
                              if (item.location != null) ...<Widget>[
                                const SizedBox(height: 8),
                                Row(
                                  children: <Widget>[
                                    const Icon(Icons.place, size: 14, color: _textSecondary),
                                    const SizedBox(width: 4),
                                    Text(item.location!, style: const TextStyle(color: _textSecondary, fontSize: 12)),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (!item.isRead) Container(width: 8, height: 8, decoration: const BoxDecoration(color: _ngoBlue, shape: BoxShape.circle)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// Helpers
IconData _iconFor(final NotificationType type) {
  switch (type) {
    case NotificationType.task:
      return Icons.task_alt;
    case NotificationType.attendance:
      return Icons.access_time;
    case NotificationType.announcement:
      return Icons.campaign_outlined;
    case NotificationType.fieldUpdate:
      return Icons.place;
    case NotificationType.eventAlert:
      return Icons.warning_amber_rounded;
    case NotificationType.visualMedia:
      return Icons.image_outlined;
  }
}

Color _priorityColor(final NotificationPriority p) {
  switch (p) {
    case NotificationPriority.urgent:
      return _ngoError;
    case NotificationPriority.important:
      return _ngoOrange;
    case NotificationPriority.info:
      return _ngoBlue;
  }
}

String _priorityLabel(final NotificationPriority p) {
  switch (p) {
    case NotificationPriority.urgent:
      return 'Urgent';
    case NotificationPriority.important:
      return 'Important';
    case NotificationPriority.info:
      return 'Info';
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.bg, this.padding});
  final Widget child;
  final Color? bg;
  final EdgeInsetsGeometry? padding;
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: (bg ?? Theme.of(context).colorScheme.surface),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const <BoxShadow>[BoxShadow(color: Color(0x1F000000), blurRadius: 16, offset: Offset(0, 8))],
      ),
      padding: padding ?? const EdgeInsets.all(16),
      child: child,
    );
  }
}

class _ChipButton extends StatelessWidget {
  const _ChipButton({required this.label, required this.active, required this.onTap});
  final String label;
  final bool active;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: active ? _ngoGreen : Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: const <BoxShadow>[BoxShadow(color: Color(0x0F000000), blurRadius: 8, offset: Offset(0, 4))],
          ),
          child: Text(label, style: TextStyle(color: active ? Colors.white : _textSecondary, fontSize: 13, fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }
}


