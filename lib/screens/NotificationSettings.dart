import 'package:flutter/material.dart';

// Top-level tokens used by helper widgets in this file
const Color _ngoGreen = Color(0xFF16A34A);
const Color _ngoBlue = Color(0xFF2563EB);
const Color _ngoOrange = Color(0xFFF59E0B);
const Color _ngoError = Color(0xFFB91C1C);
const Color _textPrimary = Color(0xFF111827);
const Color _textSecondary = Color(0xFF6B7280);
const Color _neutralBg = Color(0xFFF3F4F6);
const Color _border = Color(0xFFE5E7EB);

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  static const Color _ngoGreen = Color(0xFF16A34A);
  static const Color _ngoBlue = Color(0xFF2563EB);
  static const Color _ngoOrange = Color(0xFFF59E0B);
  static const Color _ngoError = Color(0xFFB91C1C);
  static const Color _textPrimary = Color(0xFF111827);
  static const Color _textSecondary = Color(0xFF6B7280);
  static const Color _neutralBg = Color(0xFFF3F4F6);
  static const Color _border = Color(0xFFE5E7EB);

  bool _taskAlerts = true;
  bool _attendanceReminders = true;
  bool _leaveRequests = false;
  bool _emergencyAlerts = true;

  void _handleSave() {
    // Replace with persistence logic as needed
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Notification preferences saved')),
    );
    widget.onBack();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _neutralBg,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            // Header gradient
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 80),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[_ngoGreen, _ngoBlue],
                ),
              ),
              child: Row(
                children: const <Widget>[
                  _BackButton(),
                  SizedBox(width: 8),
                  Text('Notification Preferences', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                ],
              ),
            ),

            // Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, -56, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    // Big bell icon card
                    Center(
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: const <BoxShadow>[BoxShadow(color: Color(0x33000000), blurRadius: 18, offset: Offset(0, 10))]),
                        alignment: Alignment.center,
                        child: const Icon(Icons.notifications_none, size: 40, color: _ngoGreen),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _Card(
                      child: const Text(
                        'Manage your notification preferences to stay updated with important alerts and reminders',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: _textSecondary, fontSize: 13),
                      ),
                    ),

                    const SizedBox(height: 12),
                    // Options
                    _PreferenceTile(
                      color: _ngoGreen,
                      icon: Icons.check_circle,
                      title: 'Task Alerts',
                      description: 'Get notified about new tasks and updates',
                      value: _taskAlerts,
                      onChanged: (bool v) => setState(() => _taskAlerts = v),
                    ),
                    const SizedBox(height: 12),
                    _PreferenceTile(
                      color: _ngoBlue,
                      icon: Icons.calendar_today,
                      title: 'Attendance Reminders',
                      description: 'Daily check-in and check-out reminders',
                      value: _attendanceReminders,
                      onChanged: (bool v) => setState(() => _attendanceReminders = v),
                    ),
                    const SizedBox(height: 12),
                    _PreferenceTile(
                      color: _ngoOrange,
                      icon: Icons.description_outlined,
                      title: 'Leave Requests',
                      description: 'Updates on leave request status',
                      value: _leaveRequests,
                      onChanged: (bool v) => setState(() => _leaveRequests = v),
                    ),
                    const SizedBox(height: 12),
                    _PreferenceTile(
                      color: _ngoError,
                      icon: Icons.warning_amber_rounded,
                      title: 'Emergency Alerts',
                      description: 'Critical and urgent notifications',
                      value: _emergencyAlerts,
                      onChanged: (bool v) => setState(() => _emergencyAlerts = v),
                    ),

                    const SizedBox(height: 16),
                    SizedBox(
                      height: 52,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _ngoGreen,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          shadowColor: Colors.black26,
                          elevation: 8,
                        ),
                        onPressed: _handleSave,
                        child: const Text('Save Preferences', style: TextStyle(fontWeight: FontWeight.w600)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'You can change these settings anytime from your profile',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: _textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton();
  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: Navigator.of(context).maybePop,
      icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const <BoxShadow>[BoxShadow(color: Color(0x1F000000), blurRadius: 16, offset: Offset(0, 8))],
      ),
      padding: const EdgeInsets.all(16),
      child: child,
    );
  }
}

class _PreferenceTile extends StatelessWidget {
  const _PreferenceTile({
    required this.color,
    required this.icon,
    required this.title,
    required this.description,
    required this.value,
    required this.onChanged,
  });

  final Color color;
  final IconData icon;
  final String title;
  final String description;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
            alignment: Alignment.center,
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: const TextStyle(color: _textPrimary, fontSize: 14, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(description, style: const TextStyle(color: _textSecondary, fontSize: 13)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Switch(
            value: value,
            activeColor: _ngoGreen,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}


