import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../theme/theme_controller.dart';
import '../services/auth_service.dart';
import '../services/employee_service.dart';
import '../services/performance_service.dart';
import '../services/pdf_report_service.dart';
import '../models/employee_model.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
// Top-level tokens used by helper widgets in this file
const Color _ngoGreen = Color(0xFF16A34A);
const Color _ngoBlue = Color(0xFF2563EB);
const Color _ngoOrange = Color(0xFFF59E0B);
const Color _ngoError = Color(0xFFB91C1C);
const Color _textPrimary = Color(0xFF111827);
const Color _textSecondary = Color(0xFF6B7280);
const Color _neutralBg = Color(0xFFF3F4F6);
const Color _border = Color(0xFFE5E7EB);

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const Color _ngoGreen = Color(0xFF16A34A);
  static const Color _ngoBlue = Color(0xFF2563EB);
  static const Color _ngoOrange = Color(0xFFF59E0B);
  static const Color _ngoError = Color(0xFFB91C1C);
  static const Color _textPrimary = Color(0xFF111827);
  static const Color _textSecondary = Color(0xFF6B7280);
  static const Color _neutralBg = Color(0xFFF3F4F6);
  static const Color _border = Color(0xFFE5E7EB);

  bool _showLogoutConfirm = false;
  bool _darkMode = false;
  String _selectedLanguage = 'English';
  final bool _pushNotifications = true;
  final bool _locationServices = true;
  bool _isGeneratingReport = false;

  final AuthService _authService = AuthService();
  final EmployeeService _employeeService = EmployeeService();
  final PerformanceService _performanceService = PerformanceService();
  final PDFReportService _pdfReportService = PDFReportService();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Stream for real-time employee profile updates
  Stream<EmployeeModel?> get _employeeStream {
    final String? uid = _authService.currentUser?.uid;
    if (uid == null) {
      return Stream<EmployeeModel?>.value(null);
    }
    return _employeeService.streamEmployeeByUid(uid);
  }

  void _handleLogout() async {
    await _authService.logout();
    // Close app completely
    if (mounted) {
      SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final String? uid = _authService.currentUser?.uid;
    
    if (uid == null) {
      return Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface,
        body: const Center(
          child: Text('User not logged in'),
        ),
      );
    }

    return StreamBuilder<EmployeeModel?>(
      stream: _employeeStream,
      builder: (BuildContext context, AsyncSnapshot<EmployeeModel?> snapshot) {
        // Loading state - only show on first connection attempt
        if (snapshot.connectionState == ConnectionState.waiting && 
            !snapshot.hasData && 
            !snapshot.hasError) {
          return Scaffold(
            backgroundColor: Theme.of(context).colorScheme.surface,
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        // Error state
        if (snapshot.hasError) {
          return Scaffold(
            backgroundColor: Theme.of(context).colorScheme.surface,
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  const Icon(Icons.error_outline, size: 64, color: _ngoError),
                  const SizedBox(height: 16),
                  Text(
                    'Error: ${snapshot.error}',
                    style: const TextStyle(color: _textPrimary, fontSize: 16),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }

        // No data state
        final EmployeeModel? employee = snapshot.data;
        if (employee == null) {
          return Scaffold(
            backgroundColor: Theme.of(context).colorScheme.surface,
            body: const Center(
              child: Text('Employee profile not found'),
            ),
          );
        }

        // Build profile UI with employee data
        return _buildProfileUI(employee);
      },
    );
  }

  /// Show language selector dialog
  Future<void> _showLanguageSelector(BuildContext context, String employeeId, String currentLanguage) async {
    final String? selected = await showDialog<String>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Select Language'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                title: const Text('English'),
                leading: Radio<String>(
                  value: 'en',
                  groupValue: currentLanguage,
                  onChanged: (String? value) => Navigator.pop(context, value),
                ),
              ),
              ListTile(
                title: const Text('Sinhala'),
                leading: Radio<String>(
                  value: 'si',
                  groupValue: currentLanguage,
                  onChanged: (String? value) => Navigator.pop(context, value),
                ),
              ),
              ListTile(
                title: const Text('Tamil'),
                leading: Radio<String>(
                  value: 'ta',
                  groupValue: currentLanguage,
                  onChanged: (String? value) => Navigator.pop(context, value),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (selected != null && selected != currentLanguage) {
      await _performanceService.updateLanguage(employeeId, selected);
      setState(() {
        _selectedLanguage = selected == 'en' ? 'English' : (selected == 'si' ? 'Sinhala' : 'Tamil');
      });
    }
  }

  /// Generate monthly PDF report
  Future<void> _generateMonthlyReport(EmployeeModel employee) async {
    setState(() {
      _isGeneratingReport = true;
    });

    try {
      final DateTime currentMonth = DateTime.now();
      final String? filePath = await _pdfReportService.generateMonthlyReport(
        employeeId: employee.uid,
        employeeName: employee.fullName,
        month: currentMonth,
      );

      if (mounted) {
        if (filePath != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Report saved to: $filePath'),
              duration: const Duration(seconds: 4),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to generate report. Please check permissions.')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isGeneratingReport = false;
        });
      }
    }
  }

  Widget _buildPerformanceStats(int tasksCompleted, double attendanceRate, int leaveBalance, int impactPoints) {
    return GridView.count(
      shrinkWrap: true,
      crossAxisCount: 2,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      children: <Widget>[
        _StatCard(
          label: 'Tasks Completed',
          value: '$tasksCompleted',
          icon: Icons.emoji_events,
          color: _ngoGreen,
        ),
        _StatCard(
          label: 'Attendance Rate',
          value: '${attendanceRate.toStringAsFixed(0)}%',
          icon: Icons.calendar_today,
          color: _ngoBlue,
        ),
        _StatCard(
          label: 'Leave Balance',
          value: '$leaveBalance days',
          icon: Icons.description_outlined,
          color: _ngoOrange,
        ),
        _StatCard(
          label: 'Impact Points',
          value: '$impactPoints',
          icon: Icons.emoji_events,
          color: _ngoGreen,
        ),
      ],
    );
  }

  Widget _buildProfileUI(EmployeeModel employee) {
    // Update getters to use the employee parameter
    final String name = employee.fullName;
    final String role = employee.role;
    final String empId = employee.employeeId;
    final String email = employee.email;
    final String phone = employee.phone;
    final String address = employee.address ?? 'Not provided';
    final String workLocation = employee.workLocation ?? 'Not specified';
    final String emergencyContact = employee.emergencyContact ?? 'Not provided';

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: Stack(
        children: <Widget>[
          SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  // Header
                  Container(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 80),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: <Color>[_ngoGreen, _ngoBlue],
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        const Text('Profile', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                        IconButton(
                          onPressed: () async {
                            // Get current employee data for edit screen
                            final String? uid = _authService.currentUser?.uid;
                            if (uid == null) return;
                            
                            final EmployeeModel? currentEmployee = await _employeeService.getEmployeeByUid(uid);
                            if (currentEmployee == null) return;

                            await Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => ProfileEditScreen(
                                initialName: currentEmployee.fullName,
                                initialRole: currentEmployee.role,
                                initialEmpId: currentEmployee.employeeId,
                                initialEmail: currentEmployee.email,
                                initialPhone: currentEmployee.phone,
                                initialAddress: currentEmployee.address ?? '',
                              )),
                            );
                            // Profile will auto-update via StreamBuilder - no need to reload
                          },
                          icon: const Icon(Icons.settings, color: Colors.white, size: 24),
                        ),
                      ],
                    ),
                  ),

                  // Profile Card
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Transform.translate(
                      offset: const Offset(0, -56),
                      child: Column(
                        children: <Widget>[
                          _Card(
                            child: Column(
                              children: <Widget>[
                                const SizedBox(height: 8),
                                Container(
                                  width: 96,
                                  height: 96,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 4),
                                    boxShadow: const <BoxShadow>[BoxShadow(color: Color(0x33000000), blurRadius: 16, offset: Offset(0, 8))],
                                  ),
                                  child: const CircleAvatar(
                                    backgroundColor: _ngoGreen,
                                    child: Text('SA', style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w700)),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(name, style: const TextStyle(color: _textPrimary, fontSize: 20, fontWeight: FontWeight.w700)),
                                const SizedBox(height: 4),
                                Text(role.toUpperCase(), style: const TextStyle(color: _textSecondary, fontSize: 13)),
                                const SizedBox(height: 4),
                                Text('Employee ID: $empId', style: const TextStyle(color: _textSecondary, fontSize: 13)),
                                const SizedBox(height: 12),
                                Container(height: 1, color: Theme.of(context).dividerColor),
                                const SizedBox(height: 12),
                                _ContactRow(icon: Icons.mail_outline, text: email),
                                const SizedBox(height: 8),
                                _ContactRow(icon: Icons.phone, text: phone),
                                const SizedBox(height: 8),
                                if (address != 'Not provided')
                                  _ContactRow(icon: Icons.place, text: address),
                                if (workLocation != 'Not specified') ...<Widget>[
                                  const SizedBox(height: 8),
                                  _ContactRow(icon: Icons.business, text: 'Work: $workLocation'),
                                ],
                                if (emergencyContact != 'Not provided') ...<Widget>[
                                  const SizedBox(height: 8),
                                  _ContactRow(icon: Icons.emergency, text: 'Emergency: $emergencyContact'),
                                ],
                              ],
                            ),
                          ),

                          // Additional Employee Information
                          if (employee.designation != null || 
                              employee.employmentType != null || 
                              employee.status != null ||
                              (employee.skills.isNotEmpty)) ...<Widget>[
                            const SizedBox(height: 8),
                            _Card(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  const Text('Employee Details', style: TextStyle(color: _textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 12),
                                  if (employee.designation != null)
                                    _DetailRow(label: 'Designation', value: employee.designation!),
                                  if (employee.employmentType != null) ...<Widget>[
                                    const SizedBox(height: 8),
                                    _DetailRow(label: 'Employment Type', value: employee.employmentType!),
                                  ],
                                  if (employee.status != null) ...<Widget>[
                                    const SizedBox(height: 8),
                                    _DetailRow(
                                      label: 'Status',
                                      value: employee.status!.toUpperCase(),
                                      valueColor: employee.status == 'active' ? _ngoGreen : _textSecondary,
                                    ),
                                  ],
                                  if (employee.joinDate != null) ...<Widget>[
                                    const SizedBox(height: 8),
                                    _DetailRow(
                                      label: 'Join Date',
                                      value: '${employee.joinDate!.day}/${employee.joinDate!.month}/${employee.joinDate!.year}',
                                    ),
                                  ],
                                  if (employee.skills.isNotEmpty) ...<Widget>[
                                    const SizedBox(height: 12),
                                    const Text('Skills', style: TextStyle(color: _textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: employee.skills.map((String skill) {
                                        return Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: _ngoGreen.withValues(alpha: 0.1),
                                            borderRadius: BorderRadius.circular(16),
                                            border: Border.all(color: _ngoGreen.withValues(alpha: 0.3)),
                                          ),
                                          child: Text(
                                            skill,
                                            style: const TextStyle(color: _ngoGreen, fontSize: 12, fontWeight: FontWeight.w500),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],

                          const SizedBox(height: 8),
                          // Performance Overview
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: Text('Performance Overview', style: TextStyle(color: _textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
                          ),
                          const SizedBox(height: 12),
                          StreamBuilder<int>(
                            stream: _performanceService.streamTasksCompleted(employee.uid),
                            builder: (context, snapshot) {
                              if (snapshot.hasError) {
                                // Return default value on error
                                return _buildPerformanceStats(0, 0.0, 20, 0);
                              }
                              final int tasksCompleted = snapshot.data ?? 0;
                              return StreamBuilder<double>(
                                stream: _performanceService.streamAttendanceRate(employee.uid),
                                builder: (context, attendanceSnapshot) {
                                  if (attendanceSnapshot.hasError) {
                                    return _buildPerformanceStats(tasksCompleted, 0.0, 20, 0);
                                  }
                                  final double attendanceRate = attendanceSnapshot.data ?? 0.0;
                                  return StreamBuilder<int>(
                                    stream: _performanceService.streamLeaveBalance(employee.uid),
                                    builder: (context, leaveSnapshot) {
                                      if (leaveSnapshot.hasError) {
                                        return _buildPerformanceStats(tasksCompleted, attendanceRate, 20, 0);
                                      }
                                      final int leaveBalance = leaveSnapshot.data ?? 20;
                                      return StreamBuilder<int>(
                                        stream: _performanceService.streamImpactPoints(employee.uid),
                                        builder: (context, impactSnapshot) {
                                          if (impactSnapshot.hasError) {
                                            return _buildPerformanceStats(tasksCompleted, attendanceRate, leaveBalance, 0);
                                          }
                                          final int impactPoints = impactSnapshot.data ?? 0;
                                          return _buildPerformanceStats(tasksCompleted, attendanceRate, leaveBalance, impactPoints);
                                        },
                                      );
                                    },
                                  );
                                },
                              );
                            },
                          ),

                          const SizedBox(height: 16),
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: Text('Settings', style: TextStyle(color: _textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
                          ),
                          const SizedBox(height: 12),
                          _Card(
                            padding: EdgeInsets.zero,
                            child: Column(
                              children: <Widget>[
                                  StreamBuilder<Map<String, dynamic>>(
                                    stream: _performanceService.streamEmployeeSettings(employee.uid),
                                    builder: (context, settingsSnapshot) {
                                      final bool darkMode = settingsSnapshot.data?['darkMode'] as bool? ?? false;
                                      final String language = settingsSnapshot.data?['language'] as String? ?? 'en';
                                      
                                      // Update local state when stream updates (for UI display only)
                                      if (darkMode != _darkMode) {
                                        WidgetsBinding.instance.addPostFrameCallback((_) {
                                          if (mounted) {
                                            setState(() {
                                              _darkMode = darkMode;
                                            });
                                          }
                                        });
                                      }
                                      
                                      String languageDisplay = 'English';
                                      if (language == 'si') languageDisplay = 'Sinhala';
                                      if (language == 'ta') languageDisplay = 'Tamil';
                                      
                                      return Column(
                                        children: <Widget>[
                                          _SettingTile(
                                            leading: Icons.brightness_6,
                                            label: 'Dark Mode',
                                            value: _darkMode,
                                            onChanged: (bool v) async {
                                              // Update local state immediately for UI responsiveness
                                              setState(() => _darkMode = v);
                                              // Update theme immediately for instant feedback
                                              ThemeController.instance.modeNotifier.value = v ? ThemeMode.dark : ThemeMode.light;
                                              // Update Firestore - ThemeController listener will sync if needed
                                              try {
                                                await _performanceService.updateDarkMode(employee.uid, v);
                                              } catch (e) {
                                                // If Firestore update fails, revert local state
                                                if (mounted) {
                                                  setState(() => _darkMode = !v);
                                                  ThemeController.instance.modeNotifier.value = !v ? ThemeMode.dark : ThemeMode.light;
                                                }
                                              }
                                            },
                                          ),
                                        Divider(height: 1, color: Theme.of(context).dividerColor),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: <Widget>[
                                              const _LeadingIconText(icon: Icons.public, text: 'Language'),
                                              GestureDetector(
                                                onTap: () => _showLanguageSelector(context, employee.uid, language),
                                                child: Text(
                                                  languageDisplay,
                                                  style: const TextStyle(color: _textSecondary, fontSize: 13),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 16),
                          _Card(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                const Text('Reports & Analytics', style: TextStyle(color: _textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
                                const SizedBox(height: 6),
                                const Text('Download your performance report and activity summary', style: TextStyle(color: _textSecondary, fontSize: 13)),
                                const SizedBox(height: 12),
                                SizedBox(
                                  height: 48,
                                  child: ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: _ngoGreen,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    ),
                                    onPressed: _isGeneratingReport ? null : () => _generateMonthlyReport(employee),
                                    icon: _isGeneratingReport
                                        ? const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                            ),
                                          )
                                        : const Icon(Icons.download, color: Colors.white),
                                    label: Text(
                                      _isGeneratingReport ? 'Generating...' : 'Export Monthly Report',
                                      style: const TextStyle(fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 12),
                          SizedBox(
                            height: 48,
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(width: 2, color: _ngoError),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              onPressed: () => setState(() => _showLogoutConfirm = true),
                              icon: const Icon(Icons.logout, color: _ngoError),
                              label: const Text('Logout', style: TextStyle(color: _ngoError, fontWeight: FontWeight.w600)),
                            ),
                          ),

                          const SizedBox(height: 12),
                          const Text('Version 1.0.0 • Build 2025.10.04', textAlign: TextAlign.center, style: TextStyle(color: _textSecondary, fontSize: 12)),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (_showLogoutConfirm)
            Positioned.fill(
              child: GestureDetector(
                onTap: () => setState(() => _showLogoutConfirm = false),
                child: Container(
                  color: Colors.black.withValues(alpha: 0.4),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.all(24),
                  child: GestureDetector(
                    onTap: () {},
                    child: Container(
                      width: 360,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: const <BoxShadow>[BoxShadow(color: Color(0x33000000), blurRadius: 24, offset: Offset(0, 12))],
                      ),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(color: _ngoError.withValues(alpha: 0.1), shape: BoxShape.circle),
                            alignment: Alignment.center,
                            child: const Icon(Icons.logout, color: _ngoError, size: 28),
                          ),
                          const SizedBox(height: 12),
                          const Text('Logout Confirmation', style: TextStyle(color: _textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          const Text('Are you sure for leaving this app?', style: TextStyle(color: _textSecondary, fontSize: 13)),
                          const SizedBox(height: 16),
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(width: 2, color: _border),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                  onPressed: () => setState(() => _showLogoutConfirm = false),
                                  child: const Text('No', style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w600)),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _ngoError,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                  onPressed: _handleLogout,
                                  child: const Text('Yes', style: TextStyle(fontWeight: FontWeight.w600)),
                                ),
                              ),
                            ],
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

class _Card extends StatelessWidget {
  const _Card({required this.child, this.padding});
  final Widget child;
  final EdgeInsetsGeometry? padding;
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const <BoxShadow>[BoxShadow(color: Color(0x1F000000), blurRadius: 16, offset: Offset(0, 8))],
      ),
      padding: padding ?? const EdgeInsets.all(16),
      child: child,
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Icon(icon, size: 16, color: _textSecondary),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            text,
            style: const TextStyle(color: _textPrimary, fontSize: 14),
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.valueColor,
  });
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: const TextStyle(color: _textSecondary, fontSize: 13, fontWeight: FontWeight.w500),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              color: valueColor ?? _textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value, required this.icon, required this.color});
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
            alignment: Alignment.center,
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(color: _textPrimary, fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: _textSecondary, fontSize: 12)),
        ],
      ),
    );
  }
}

class _SettingTile extends StatelessWidget {
  const _SettingTile({required this.leading, required this.label, required this.value, required this.onChanged});
  final IconData leading;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          _LeadingIconText(icon: leading, text: label),
          Switch(value: value, onChanged: onChanged, activeColor: _ngoGreen),
        ],
      ),
    );
  }
}

class _LeadingIconText extends StatelessWidget {
  const _LeadingIconText({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(icon, size: 20, color: _textSecondary),
        const SizedBox(width: 8),
        Text(text, style: const TextStyle(color: _textPrimary, fontSize: 14)),
      ],
    );
  }
}


class ProfileEditScreen extends StatefulWidget {
  const ProfileEditScreen({
    super.key,
    this.initialName = 'Sarah Anderson',
    this.initialRole = 'Field Coordinator',
    this.initialEmpId = 'EMP-2024-1547',
    this.initialEmail = 'sarah.anderson@ngo.org',
    this.initialPhone = '+1 (555) 123-4567',
    this.initialAddress = 'District 5, Zone A',
  });

  final String initialName;
  final String initialRole;
  final String initialEmpId;
  final String initialEmail;
  final String initialPhone;
  final String initialAddress;

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  bool _isEditing = false;
  final FocusNode _nameFocus = FocusNode();
  bool _hasSelfie = false;
  bool _showSelfieOverlay = false;
  final ImagePicker _picker = ImagePicker();
  XFile? _selfieFile;
  bool _isSaving = false;

  final AuthService _authService = AuthService();
  final EmployeeService _employeeService = EmployeeService();

  // Seeded example data (would normally come from a repository/service)
  late final TextEditingController _nameCtrl;
  late final TextEditingController _roleCtrl;
  late final TextEditingController _empIdCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _addressCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initialName);
    _roleCtrl = TextEditingController(text: widget.initialRole);
    _empIdCtrl = TextEditingController(text: widget.initialEmpId);
    _emailCtrl = TextEditingController(text: widget.initialEmail);
    _phoneCtrl = TextEditingController(text: widget.initialPhone);
    _addressCtrl = TextEditingController(text: widget.initialAddress);
    // Rebuild header preview live while typing
    _nameCtrl.addListener(_triggerRebuild);
    _roleCtrl.addListener(_triggerRebuild);
    _empIdCtrl.addListener(_triggerRebuild);
    _emailCtrl.addListener(_triggerRebuild);
    _phoneCtrl.addListener(_triggerRebuild);
    _addressCtrl.addListener(_triggerRebuild);
  }

  void _triggerRebuild() {
    if (!mounted) return;
    if (_isEditing) setState(() {});
  }

  @override
  void dispose() {
    _nameFocus.dispose();
    _nameCtrl.removeListener(_triggerRebuild);
    _roleCtrl.removeListener(_triggerRebuild);
    _empIdCtrl.removeListener(_triggerRebuild);
    _emailCtrl.removeListener(_triggerRebuild);
    _phoneCtrl.removeListener(_triggerRebuild);
    _addressCtrl.removeListener(_triggerRebuild);
    _nameCtrl.dispose();
    _roleCtrl.dispose();
    _empIdCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  void _toggleEdit() {
    setState(() => _isEditing = !_isEditing);
    if (_isEditing) {
      // Give the framework a moment, then focus the first field
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) FocusScope.of(context).requestFocus(_nameFocus);
      });
    } else {
      FocusScope.of(context).unfocus();
    }
  }

  Future<void> _save() async {
    if (_isSaving) return;

    setState(() {
      _isEditing = false;
      _isSaving = true;
    });

    try {
      // Prepare updated data for Firestore
      // Only backend logic - no UI changes
      final Map<String, dynamic> updatedData = <String, dynamic>{
        'fullName': _nameCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        if (_addressCtrl.text.trim().isNotEmpty) 'address': _addressCtrl.text.trim(),
        if (_roleCtrl.text.trim().isNotEmpty) 'designation': _roleCtrl.text.trim(),
        if (_emailCtrl.text.trim().isNotEmpty) 'email': _emailCtrl.text.trim(),
        // Add workLocation if there's a controller for it
        // Note: If workLocation field exists in the form, add it here
      };

      // Update Firestore using static method
      await EmployeeService.updateProfile(updatedData);

      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated')),
        );
      }

      // Close edit screen - Profile will auto-update via StreamBuilder
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save: ${e.toString()}')),
        );
      }
      setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile Settings'),
        actions: <Widget>[
          IconButton(
            tooltip: _isEditing ? 'Disable Edit' : 'Edit',
            onPressed: _toggleEdit,
            icon: Icon(_isEditing ? Icons.close : Icons.edit),
          ),
        ],
      ),
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: Stack(
          children: <Widget>[
            SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
              // Profile card with initials
              _Card(
                child: Column(
                  children: <Widget>[
                    Stack(
                      clipBehavior: Clip.none,
                      children: <Widget>[
                        Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 4),
                            boxShadow: const <BoxShadow>[BoxShadow(color: Color(0x33000000), blurRadius: 16, offset: Offset(0, 8))],
                          ),
                          child: const CircleAvatar(
                            backgroundColor: _ngoGreen,
                            child: Text('SA', style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w700)),
                          ),
                        ),
                        if (_hasSelfie)
                          Positioned(
                            right: -2,
                            bottom: -2,
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: const BoxDecoration(color: _ngoGreen, shape: BoxShape.circle),
                              alignment: Alignment.center,
                              child: const Icon(Icons.camera_alt, size: 16, color: Colors.white),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(_nameCtrl.text, style: const TextStyle(color: _textPrimary, fontSize: 20, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(_roleCtrl.text, style: const TextStyle(color: _textSecondary, fontSize: 13)),
                    const SizedBox(height: 4),
                    Text('Employee ID: ${_empIdCtrl.text}', style: const TextStyle(color: _textSecondary, fontSize: 13)),
                    if (_isEditing) ...<Widget>[
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          SizedBox(
                            height: 40,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _ngoGreen,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: () => setState(() => _showSelfieOverlay = true),
                              icon: const Icon(Icons.camera_alt, color: Colors.white, size: 18),
                              label: const Text('Add Selfie', style: TextStyle(fontWeight: FontWeight.w600)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            height: 40,
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: _border, width: 2),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: _hasSelfie ? () => setState(() => _hasSelfie = false) : null,
                              child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w600, color: _textPrimary)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 12),
              // Editable form card
              _Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _EditField(
                      label: 'Full Name',
                      controller: _nameCtrl,
                      enabled: _isEditing,
                      icon: Icons.person_outline,
          focusNode: _nameFocus,
          textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 12),
                    _EditField(
                      label: 'Role / Designation',
                      controller: _roleCtrl,
                      enabled: _isEditing,
                      icon: Icons.badge_outlined,
          textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 12),
                    _EditField(
                      label: 'Employee ID (Read-only)',
                      controller: _empIdCtrl,
                      enabled: false,
                      icon: Icons.confirmation_number_outlined,
          textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 12),
                    _EditField(
                      label: 'Email',
                      controller: _emailCtrl,
                      enabled: _isEditing,
                      icon: Icons.mail_outline,
                      keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 12),
                    _EditField(
                      label: 'Phone Number',
                      controller: _phoneCtrl,
                      enabled: _isEditing,
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 12),
                    _EditField(
                      label: 'Address / Zone',
                      controller: _addressCtrl,
                      enabled: _isEditing,
                      icon: Icons.place_outlined,
                      maxLines: 2,
          textInputAction: TextInputAction.done,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _ngoGreen,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 6,
                    shadowColor: Colors.black26,
                  ),
                  onPressed: (_isEditing && !_isSaving) ? _save : null,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Icon(Icons.save, color: Colors.white),
                  label: Text(
                    _isSaving ? 'Saving...' : 'Save Changes',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              ],
            ),
            ),

            if (_showSelfieOverlay)
              Positioned.fill(
                child: Container(
                  color: Colors.black.withValues(alpha: 0.5),
                  alignment: Alignment.center,
                  child: Container(
                    width: 360,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: const <BoxShadow>[BoxShadow(color: Color(0x33000000), blurRadius: 24, offset: Offset(0, 12))],
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        const Text('Take a Selfie', textAlign: TextAlign.center, style: TextStyle(color: _textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 12),
                        Container(
                          height: 200,
                          decoration: BoxDecoration(
                            color: _neutralBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: _border),
                          ),
                          alignment: Alignment.center,
                          child: _selfieFile == null
                              ? const Icon(Icons.camera_alt, size: 48, color: _textSecondary)
                              : ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.network(
                                    _selfieFile!.path,
                                    fit: BoxFit.cover,
                                    height: 200,
                                    width: double.infinity,
                                  ),
                                ),
                        ),
                        const SizedBox(height: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: OutlinedButton.icon(
                                    icon: const Icon(Icons.camera_alt),
                                    style: OutlinedButton.styleFrom(
                                      side: const BorderSide(color: _border, width: 2),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    ),
                                    onPressed: () async {
                                      final XFile? photo = await _picker.pickImage(source: ImageSource.camera, preferredCameraDevice: CameraDevice.front);
                                      if (photo != null) {
                                        setState(() {
                                          _selfieFile = photo;
                                          _hasSelfie = true;
                                        });
                                      }
                                    },
                                    label: const Text('Camera', style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w600)),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    icon: const Icon(Icons.photo_library_outlined),
                                    style: OutlinedButton.styleFrom(
                                      side: const BorderSide(color: _border, width: 2),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    ),
                                    onPressed: () async {
                                      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
                                      if (image != null) {
                                        setState(() {
                                          _selfieFile = image;
                                          _hasSelfie = true;
                                        });
                                      }
                                    },
                                    label: const Text('Gallery', style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w600)),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      side: const BorderSide(color: _border, width: 2),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    ),
                                    onPressed: () => setState(() => _showSelfieOverlay = false),
                                    child: const Text('Close', style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w600)),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: _ngoGreen,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    ),
                                    onPressed: () {
                                      if (_selfieFile != null) {
                                        setState(() => _showSelfieOverlay = false);
                                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Selfie saved')));
                                      } else {
                                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please take or select a selfie')));
                                      }
                                    },
                                    child: const Text('Use This', style: TextStyle(fontWeight: FontWeight.w600)),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _EditField extends StatelessWidget {
  const _EditField({
    required this.label,
    required this.controller,
    required this.enabled,
    required this.icon,
    this.maxLines = 1,
    this.keyboardType,
    this.focusNode,
    this.textInputAction,
  });

  final String label;
  final TextEditingController controller;
  final bool enabled;
  final IconData icon;
  final int maxLines;
  final TextInputType? keyboardType;
  final FocusNode? focusNode;
  final TextInputAction? textInputAction;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label, style: const TextStyle(color: _textPrimary, fontWeight: FontWeight.w600, fontSize: 14)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          enabled: enabled,
          maxLines: maxLines,
          keyboardType: keyboardType,
          focusNode: focusNode,
          textInputAction: textInputAction,
          cursorColor: _ngoGreen,
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: _textSecondary),
            filled: true,
            fillColor: _neutralBg,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }
}

// Selfie capture overlay (placeholder camera UI)
// Displayed from ProfileEditScreen when _showSelfieOverlay is true


