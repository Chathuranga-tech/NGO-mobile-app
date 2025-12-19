import 'package:flutter/material.dart';
import '../ui/BottomNav.dart';
import 'Dashboard.dart';
import 'Tasks.dart';
import 'LocationTracking.dart';
import 'Notifications.dart';
import 'Profile.dart';
import 'FieldReport.dart';
import 'Attendance.dart';
import 'LeaveRequest.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  String _activeTab = 'dashboard';

  void _setTab(final String tab) {
    if (_activeTab == tab) return;
    setState(() => _activeTab = tab);
  }

  int get _tabIndex {
    switch (_activeTab) {
      case 'dashboard':
        return 0;
      case 'tasks':
        return 1;
      case 'map':
        return 2;
      case 'notifications':
        return 3;
      case 'profile':
        return 4;
      default:
        return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tabIndex,
        children: <Widget>[
          // Dashboard
          DashboardScreen(
            onNavigate: (final String screen) {
              switch (screen) {
                case 'dashboard':
                case 'tasks':
                case 'map':
                case 'notifications':
                case 'profile':
                  _setTab(screen);
                  break;
                case 'field-report':
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => FieldReportScreen(onBack: () => Navigator.of(context).pop()),
                    ),
                  );
                  break;
                case 'attendance':
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => AttendanceScreen(onBack: () => Navigator.of(context).pop()),
                    ),
                  );
                  break;
                case 'leave':
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => LeaveRequestScreen(onBack: () => Navigator.of(context).pop()),
                    ),
                  );
                  break;
                default:
                  break;
              }
            },
          ),
          // Tasks
          TasksScreen(onNavigate: (final String _) {}),
          // Map
          const LocationTrackingScreen(),
          // Notifications
          NotificationsScreen(onBack: () {}),
          // Profile
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: BottomNav(activeTab: _activeTab, onTabChange: _setTab),
    );
  }
}


