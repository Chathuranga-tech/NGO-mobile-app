import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../services/attendance_service.dart';
import '../services/employee_service.dart';

// Top-level tokens used by helper widgets in this file
const Color _ngoGreen = Color(0xFF16A34A);
const Color _ngoBlue = Color(0xFF2563EB);
const Color _ngoOrange = Color(0xFFF59E0B);
const Color _ngoError = Color(0xFFB91C1C);
const Color _textPrimary = Color(0xFF111827);
const Color _textSecondary = Color(0xFF6B7280);
const Color _neutralBg = Color(0xFFF3F4F6);
const Color _border = Color(0xFFE5E7EB);

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  static const Color _ngoGreen = Color(0xFF16A34A);
  static const Color _ngoBlue = Color(0xFF2563EB);
  static const Color _ngoOrange = Color(0xFFF59E0B);
  static const Color _ngoError = Color(0xFFB91C1C);
  static const Color _textPrimary = Color(0xFF111827);
  static const Color _textSecondary = Color(0xFF6B7280);
  static const Color _neutralBg = Color(0xFFF3F4F6);
  static const Color _border = Color(0xFFE5E7EB);

  bool _showCamera = false;
  bool _checkedIn = false;
  DateTime? _selectedDate = DateTime.now();
  final ImagePicker _picker = ImagePicker();
  XFile? _selfieImage;
  
  // New attendance service
  final AttendanceService _attendanceService = AttendanceService();
  final EmployeeService _employeeService = EmployeeService();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  // State management
  bool _isLoading = false;
  bool _isCheckingIn = false;
  bool _isCheckingOut = false;
  String? _checkInTime;
  String? _checkOutTime;
  bool _hasCheckIn = false;
  bool _hasCheckOut = false;
  String? _todayStatus;
  Map<String, int> _stats = <String, int>{
    'present': 0,
    'absent': 0,
    'late': 0,
    'percentage': 0,
  };
  List<Map<String, String>> _attendanceData = <Map<String, String>>[];
  StreamSubscription<List<Map<String, dynamic>>>? _attendanceSubscription;

  @override
  void initState() {
    super.initState();
    _loadAttendanceData();
    _checkTodayStatus();
  }

  /// Check today's attendance status
  Future<void> _checkTodayStatus() async {
    final String? uid = _auth.currentUser?.uid;
    if (uid == null) return;

    final Map<String, dynamic>? status = await _attendanceService.getTodayStatus(uid);
    if (mounted && status != null) {
      setState(() {
        _hasCheckIn = status['hasCheckIn'] as bool? ?? false;
        _hasCheckOut = status['hasCheckOut'] as bool? ?? false;
        _todayStatus = status['status'] as String?;
        _checkInTime = status['checkInTime'] as String?;
        _checkOutTime = status['checkOutTime'] as String?;
        _checkedIn = _hasCheckIn && !_hasCheckOut;
      });
    }
  }

  /// Load attendance history and stats
  Future<void> _loadAttendanceData() async {
    final String? uid = _auth.currentUser?.uid;
    if (uid == null) return;

    // Load stats
    final Map<String, int> stats = await _attendanceService.getAttendanceStats(uid);
    if (mounted) {
      setState(() {
        _stats = stats;
      });
    }

    // Load attendance history
    _attendanceSubscription?.cancel();
    _attendanceSubscription = _attendanceService.getAttendanceHistory(uid).listen((List<Map<String, dynamic>> records) {
      if (mounted) {
        setState(() {
          _attendanceData = records.map<Map<String, String>>((record) {
            final String dateStr = record['date'] as String? ?? '';
            DateTime dateTime;
            try {
              dateTime = DateFormat('yyyy-MM-dd').parse(dateStr);
            } catch (e) {
              dateTime = DateTime.now();
            }
            final String date = DateFormat('MMM d, yyyy').format(dateTime);
            
            final Map<String, dynamic>? checkIn = record['checkIn'] as Map<String, dynamic>?;
            final Map<String, dynamic>? checkOut = record['checkOut'] as Map<String, dynamic>?;
            
            final String checkInTime = checkIn?['time'] as String? ?? '-';
            final String checkOutTime = checkOut?['time'] as String? ?? '-';
            final String status = record['status'] as String? ?? 'pending';
            final double? durationHours = record['durationHours'] as double?;
            
            return <String, String>{
              'date': date,
              'checkIn': checkInTime,
              'checkOut': checkOutTime,
              'status': status,
              'durationHours': durationHours != null ? durationHours.toStringAsFixed(1) : '-',
            };
          }).toList();
        });
      }
    });
  }

  @override
  void dispose() {
    _attendanceSubscription?.cancel();
    _attendanceService.stopLiveLocationTracking();
    super.dispose();
  }

  /// Handle check-in with GPS
  Future<void> _handleCheckIn() async {
    if (_isCheckingIn || _hasCheckIn) return;

    final String? uid = _auth.currentUser?.uid;
    if (uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User not logged in')),
      );
      return;
    }

    setState(() {
      _isCheckingIn = true;
      _isLoading = true;
    });

    try {
      // Get employee name
      final employee = await _employeeService.getEmployeeByUid(uid);
      final String employeeName = employee?.fullName ?? 'Unknown';

      // Check in with GPS
      final String? attendanceId = await _attendanceService.checkIn(
        employeeId: uid,
        employeeName: employeeName,
      );

      if (!mounted) return;

      if (attendanceId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to check in. Please try again.')),
        );
      } else {
        // Success
        final String time = DateFormat('h:mm a').format(DateTime.now());
        setState(() {
          _hasCheckIn = true;
          _checkedIn = true;
          _checkInTime = time;
          _todayStatus = 'pending';
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Checked in successfully at $time')),
        );
        
        // Reload data
        await _checkTodayStatus();
        await _loadAttendanceData();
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
          _isCheckingIn = false;
          _isLoading = false;
        });
      }
    }
  }

  /// Handle check-out with GPS and optional selfie
  Future<void> _handleCheckOut() async {
    if (_isCheckingOut || !_hasCheckIn || _hasCheckOut) return;

    final String? uid = _auth.currentUser?.uid;
    if (uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User not logged in')),
      );
      return;
    }

    // Check if can check out
    final bool canCheckOut = await _attendanceService.canCheckOut(uid);
    if (!canCheckOut) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You must check in before checking out')),
      );
      return;
    }

    setState(() {
      _isCheckingOut = true;
      _isLoading = true;
    });

    try {
      File? selfieFile;
      
      // If selfie is available, use it
      if (_selfieImage != null) {
        selfieFile = File(_selfieImage!.path);
      }

      // Check out with GPS and optional selfie
      final String? error = await _attendanceService.checkOut(
        employeeId: uid,
        selfieFile: selfieFile,
      );

      if (!mounted) return;

      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error)),
        );
      } else {
        // Success
        final String time = DateFormat('h:mm a').format(DateTime.now());
        setState(() {
          _hasCheckOut = true;
          _checkedIn = false;
          _checkOutTime = time;
          _todayStatus = 'pending_checkout';
          _selfieImage = null; // Clear selfie after use
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Checked out successfully at $time')),
        );
        
        // Reload data
        await _checkTodayStatus();
        await _loadAttendanceData();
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
          _isCheckingOut = false;
          _isLoading = false;
        });
      }
    }
  }

  /// Handle check-in/out button (routes to appropriate action)
  Future<void> _handleCheckInOut() async {
    if (_hasCheckIn && !_hasCheckOut) {
      // Check out
      await _handleCheckOut();
    } else if (!_hasCheckIn) {
      // Check in
      await _handleCheckIn();
    }
  }

  Future<void> _pickDate() async {
    final DateTime now = DateTime.now();
    final DateTime first = DateTime(now.year - 1);
    final DateTime last = DateTime(now.year + 1);
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: first,
      lastDate: last,
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: Stack(
        children: <Widget>[
          SafeArea(
            child: Column(
              children: <Widget>[
                // Header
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
                        children: <Widget>[
                          IconButton(
                            onPressed: widget.onBack,
                            icon: const Icon(Icons.chevron_left, color: Colors.white, size: 28),
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text('Attendance', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                                SizedBox(height: 2),
                                Opacity(
                                  opacity: 0.8,
                                  child: Text('GPS verified check-in/out', style: TextStyle(color: Colors.white, fontSize: 12)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Stats Grid
                      Row(
                        children: <Widget>[
                          Expanded(child: _StatPill(value: '${_stats['present']}', label: 'Present')),
                          const SizedBox(width: 12),
                          Expanded(child: _StatPill(value: '${_stats['absent']}', label: 'Absent')),
                          const SizedBox(width: 12),
                          Expanded(child: _StatPill(value: '${_stats['late']}', label: 'Late')),
                          const SizedBox(width: 12),
                          Expanded(child: _StatPill(value: '${_stats['percentage']}%', label: 'Rate')),
                        ],
                      ),
                    ],
                  ),
                ),

                // Main
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        // Check-in/out Card
                        _Card(
                          child: Column(
                            children: <Widget>[
                              const SizedBox(height: 8),
                              Container(
                                width: 80,
                                height: 80,
                                decoration: BoxDecoration(
                                  color: (_checkedIn ? _ngoGreen : _ngoBlue).withValues(alpha: 0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.access_time, color: _checkedIn ? _ngoGreen : _ngoBlue, size: 40),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _checkedIn ? 'Checked In' : 'Ready to Check In',
                                style: const TextStyle(color: _textPrimary, fontSize: 18, fontWeight: FontWeight.w700),
                                textAlign: TextAlign.center,
                              ),
                              if (_hasCheckIn && _checkInTime != null) ...<Widget>[
                                const SizedBox(height: 6),
                                Text('Check-in time: $_checkInTime', style: const TextStyle(color: _textSecondary, fontSize: 13)),
                              ],
                              if (_hasCheckOut && _checkOutTime != null) ...<Widget>[
                                const SizedBox(height: 6),
                                Text('Check-out time: $_checkOutTime', style: const TextStyle(color: _textSecondary, fontSize: 13)),
                              ],
                              if (_todayStatus != null && (_todayStatus == 'pending' || _todayStatus == 'pending_checkout')) ...<Widget>[
                                const SizedBox(height: 6),
                                const Text('Waiting for admin approval', style: TextStyle(color: _ngoOrange, fontSize: 12, fontStyle: FontStyle.italic)),
                              ],
                              const SizedBox(height: 8),
                              const _LocationRow(),
                              const SizedBox(height: 16),
                              SizedBox(
                                height: 64,
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: (_hasCheckIn && !_hasCheckOut) ? _ngoOrange : _ngoGreen,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                  onPressed: (_isCheckingIn || _isCheckingOut || _hasCheckOut || (!_hasCheckIn && _isLoading)) 
                                      ? null 
                                      : _handleCheckInOut,
                                  icon: (_isCheckingIn || _isCheckingOut)
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                          ),
                                        )
                                      : const Icon(Icons.place, color: Colors.white),
                                  label: Text(
                                    _isCheckingIn
                                        ? 'Checking In...'
                                        : _isCheckingOut
                                            ? 'Checking Out...'
                                            : (_hasCheckIn && !_hasCheckOut)
                                                ? 'Check Out Now'
                                                : 'Check In Now',
                                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                height: 56,
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(width: 2, color: _border),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                  onPressed: (_hasCheckIn && !_hasCheckOut) 
                                      ? () => setState(() => _showCamera = true)
                                      : null,
                                  icon: const Icon(Icons.camera_alt, color: _textPrimary),
                                  label: const Text('Selfie Check-out (Optional)', style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w600)),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),
                        // Calendar View
                        _Card(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: const <Widget>[
                                  Icon(Icons.calendar_today, size: 18, color: _textPrimary),
                                  SizedBox(width: 8),
                                  Text('Attendance Calendar', style: TextStyle(color: _textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: _border),
                                ),
                                child: Column(
                                  children: <Widget>[
                                    Text(
                                      _selectedDate != null ? _formatDate(_selectedDate!) : 'No date selected',
                                      style: const TextStyle(color: _textPrimary),
                                    ),
                                    const SizedBox(height: 8),
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(backgroundColor: _ngoGreen, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                                      onPressed: _pickDate,
                                      child: const Text('Pick Date'),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),
                        // Attendance History
                        const Text('Recent History', style: TextStyle(color: _textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 12),
                        _attendanceData.isEmpty
                            ? const Padding(
                                padding: EdgeInsets.all(24.0),
                                child: Center(
                                  child: Text(
                                    'No attendance records yet',
                                    style: TextStyle(color: _textSecondary),
                                  ),
                                ),
                              )
                            : Column(
                                children: _attendanceData.map((Map<String, String> record) {
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: _Card(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        children: <Widget>[
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: <Widget>[
                                              Text(record['date']!, style: const TextStyle(color: _textPrimary, fontSize: 14, fontWeight: FontWeight.w700)),
                                              _StatusIcon(status: record['status']!),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                    Row(
                                      children: <Widget>[
                                        const Icon(Icons.access_time, size: 16, color: _textSecondary),
                                        const SizedBox(width: 4),
                                        Text('In: ${record['checkIn']}', style: const TextStyle(color: _textSecondary, fontSize: 12)),
                                        const SizedBox(width: 16),
                                        const Icon(Icons.access_time, size: 16, color: _textSecondary),
                                        const SizedBox(width: 4),
                                        Text('Out: ${record['checkOut']}', style: const TextStyle(color: _textSecondary, fontSize: 12)),
                                        if (record['durationHours'] != null && record['durationHours'] != '-') ...<Widget>[
                                          const SizedBox(width: 16),
                                          const Icon(Icons.timer, size: 16, color: _textSecondary),
                                          const SizedBox(width: 4),
                                          Text('${record['durationHours']}h', style: const TextStyle(color: _textSecondary, fontSize: 12)),
                                        ],
                                      ],
                                    ),
                                        ],
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Selfie options overlay
          if (_showCamera)
            Positioned.fill(
              child: Container(
                color: Colors.black.withValues(alpha: 0.5),
                alignment: Alignment.center,
                child: Container(
                  width: 360,
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: const <BoxShadow>[BoxShadow(color: Color(0x33000000), blurRadius: 24, offset: Offset(0, 12))]),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const Text('Selfie Check-out (Optional)', textAlign: TextAlign.center, style: TextStyle(color: _textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 12),
                      Container(
                        height: 200,
                        decoration: BoxDecoration(color: _neutralBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: _border)),
                        alignment: Alignment.center,
                        child: _selfieImage == null
                            ? const Icon(Icons.camera_alt, size: 48, color: _textSecondary)
                            : ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.network(_selfieImage!.path, fit: BoxFit.cover, height: 200, width: double.infinity),
                              ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: OutlinedButton.icon(
                              icon: const Icon(Icons.camera_alt),
                              style: OutlinedButton.styleFrom(side: const BorderSide(color: _border, width: 2), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                              onPressed: () async {
                                final XFile? photo = await _picker.pickImage(source: ImageSource.camera, preferredCameraDevice: CameraDevice.front);
                                if (photo != null) {
                                  setState(() => _selfieImage = photo);
                                }
                              },
                              label: const Text('Camera', style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w600)),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              icon: const Icon(Icons.photo_library_outlined),
                              style: OutlinedButton.styleFrom(side: const BorderSide(color: _border, width: 2), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                              onPressed: () async {
                                final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
                                if (image != null) {
                                  setState(() => _selfieImage = image);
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
                              style: OutlinedButton.styleFrom(side: const BorderSide(color: _border, width: 2), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                              onPressed: () => setState(() => _showCamera = false),
                              child: const Text('Close', style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w600)),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                              child: ElevatedButton(
                              style: ElevatedButton.styleFrom(backgroundColor: _ngoGreen, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                              onPressed: () {
                                if (_selfieImage != null) {
                                  setState(() {
                                    _showCamera = false;
                                  });
                                  // Selfie is saved, now proceed with check-out
                                  _handleCheckOut();
                                } else {
                                  // Allow check-out without selfie
                                  setState(() {
                                    _showCamera = false;
                                  });
                                  _handleCheckOut();
                                }
                              },
                              child: const Text('Check Out', style: TextStyle(fontWeight: FontWeight.w600)),
                            ),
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
    );
  }

  static String _formatDate(DateTime d) {
    return '${_monthAbbrev(d.month)} ${d.day}, ${d.year}';
  }

  static String _monthAbbrev(int m) {
    const List<String> months = <String>['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[m - 1];
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.value, required this.label});
  final String value;
  final String label;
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
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          const Opacity(opacity: 0.8, child: Text('Label', style: TextStyle(color: Colors.white, fontSize: 11))),
        ],
      ),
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
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const <BoxShadow>[
          BoxShadow(color: Color(0x1F000000), blurRadius: 16, offset: Offset(0, 8)),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: child,
    );
  }
}

class _LocationRow extends StatelessWidget {
  const _LocationRow();
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: const <Widget>[
        Icon(Icons.place, size: 16, color: _textSecondary),
        SizedBox(width: 6),
        Text('District 5, Zone A', style: TextStyle(color: _textSecondary, fontSize: 13)),
      ],
    );
  }
}

class _StatusIcon extends StatelessWidget {
  const _StatusIcon({required this.status});
  final String status;
  @override
  Widget build(BuildContext context) {
    switch (status) {
      case 'present':
        return const Icon(Icons.check_circle, color: _ngoGreen, size: 20);
      case 'active':
        return Container(
          width: 10,
          height: 10,
          decoration: const BoxDecoration(color: _ngoBlue, shape: BoxShape.circle),
        );
      case 'absent':
        return const Icon(Icons.cancel, color: _ngoError, size: 20);
      default:
        return const SizedBox.shrink();
    }
  }
}


