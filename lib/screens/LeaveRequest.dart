import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/leave_service.dart';
import '../models/leave_model.dart';

// Top-level tokens used by helper widgets in this file
const Color _ngoGreen = Color(0xFF16A34A);
const Color _ngoBlue = Color(0xFF2563EB);
const Color _textPrimary = Color(0xFF111827);
const Color _textSecondary = Color(0xFF6B7280);
const Color _neutralBg = Color(0xFFF3F4F6);
const Color _border = Color(0xFFE5E7EB);

class LeaveRequestScreen extends StatefulWidget {
  const LeaveRequestScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  State<LeaveRequestScreen> createState() => _LeaveRequestScreenState();
}

class _LeaveRequestScreenState extends State<LeaveRequestScreen> {
  static const Color _ngoGreen = Color(0xFF16A34A);
  static const Color _ngoBlue = Color(0xFF2563EB);
  static const Color _textPrimary = Color(0xFF111827);
  static const Color _textSecondary = Color(0xFF6B7280);
  static const Color _neutralBg = Color(0xFFF3F4F6);
  static const Color _border = Color(0xFFE5E7EB);

  String _leaveType = '';
  DateTime? _startDate;
  DateTime? _endDate;
  final TextEditingController _reasonCtrl = TextEditingController();
  bool _showSuccess = false;
  bool _isSubmitting = false;
  String? _supportingFileUrl; // For future file upload implementation

  final LeaveService _leaveService = LeaveService();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Format leave type for display
  String _formatLeaveType(String type) {
    switch (type) {
      case 'sick':
        return 'Sick Leave';
      case 'personal':
        return 'Personal Leave';
      case 'vacation':
        return 'Vacation';
      case 'emergency':
        return 'Emergency Leave';
      case 'compensatory':
        return 'Compensatory Leave';
      case 'maternity':
        return 'Maternity Leave';
      case 'paternity':
        return 'Paternity Leave';
      case 'marriage':
        return 'Marriage Leave';
      case 'funeral':
        return 'Funeral Leave';
      case 'other':
        return 'Other';
      default:
        return type;
    }
  }

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    // Validate fields
    if (_leaveType.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a leave type')),
      );
      return;
    }

    if (_startDate == null || _endDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select start and end dates')),
      );
      return;
    }

    if (_endDate!.isBefore(_startDate!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('End date must be after start date')),
      );
      return;
    }

    if (_reasonCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please provide a reason for leave')),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      // Submit leave request
      final String? error = await _leaveService.submitLeaveRequest(
        leaveType: _leaveType,
        startDate: _startDate!,
        endDate: _endDate!,
        reason: _reasonCtrl.text.trim(),
        supportingFileUrl: _supportingFileUrl,
      );

      if (error != null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error)),
          );
        }
        setState(() => _isSubmitting = false);
        return;
      }

      // Show success
      setState(() {
        _isSubmitting = false;
        _showSuccess = true;
      });

      // Reset form
      _leaveType = '';
      _startDate = null;
      _endDate = null;
      _reasonCtrl.clear();
      _supportingFileUrl = null;

      await Future<void>.delayed(const Duration(milliseconds: 2000));
      if (!mounted) return;
      
      setState(() => _showSuccess = false);
      widget.onBack();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to submit: ${e.toString()}')),
        );
      }
      setState(() => _isSubmitting = false);
    }
  }

  Future<void> _pickDate({required bool isStart}) async {
    final DateTime now = DateTime.now();
    final DateTime first = DateTime(now.year - 1);
    final DateTime last = DateTime(now.year + 1);
    final DateTime initial = isStart ? (_startDate ?? now) : (_endDate ?? _startDate ?? now);
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
          if (_endDate != null && _endDate!.isBefore(_startDate!)) {
            _endDate = _startDate;
          }
        } else {
          _endDate = picked;
        }
      });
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
                // Sticky header
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  child: Row(
                    children: <Widget>[
                      IconButton(
                        onPressed: widget.onBack,
                        icon: const Icon(Icons.chevron_left, color: _textPrimary, size: 28),
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text('Leave Request', style: TextStyle(color: _textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
                            SizedBox(height: 2),
                            Text('Apply for time off', style: TextStyle(color: _textSecondary, fontSize: 12)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Content
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        // Leave Balance
                        _Card(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              const Text('Leave Balance', style: TextStyle(color: _textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
                              const SizedBox(height: 12),
                              Builder(
                                builder: (context) {
                                  final String? uid = _auth.currentUser?.uid;
                                  if (uid == null) {
                                    return const Center(
                                      child: Padding(
                                        padding: EdgeInsets.all(24.0),
                                        child: Text('Please log in to view leave balance', style: TextStyle(color: _textSecondary)),
                                      ),
                                    );
                                  }
                                  return StreamBuilder<Map<String, int>>(
                                    stream: _leaveService.streamLeaveSummary(uid),
                                    builder: (BuildContext context, AsyncSnapshot<Map<String, int>> snapshot) {
                                      final int balanceLeaves = snapshot.data?['balanceLeaves'] ?? 0;
                                      final int approvedLeaves = snapshot.data?['approvedLeaves'] ?? 0;
                                      final int totalLeaves = snapshot.data?['totalLeaves'] ?? 0;

                                  return Row(
                                    children: <Widget>[
                                      Expanded(child: _BalancePill(value: balanceLeaves.toString(), label: 'Available', color: _ngoGreen)),
                                      const SizedBox(width: 12),
                                      Expanded(child: _BalancePill(value: approvedLeaves.toString(), label: 'Used', color: _ngoBlue)),
                                      const SizedBox(width: 12),
                                      Expanded(child: _BalancePill(value: totalLeaves.toString(), label: 'Total', color: _textSecondary)),
                                    ],
                                  );
                                    },
                                  );
                                },
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),
                        // New Request
                        _Card(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              const Text('New Request', style: TextStyle(color: _textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
                              const SizedBox(height: 16),

                              // Leave Type (as dropdown)
                              const _Label('Leave Type'),
                              const SizedBox(height: 8),
                              _Dropdown<String>(
                                value: _leaveType.isEmpty ? null : _leaveType,
                                hint: 'Select leave type',
                                items: const <DropdownMenuItem<String>>[
                                  DropdownMenuItem<String>(value: 'sick', child: Text('Sick Leave')),
                                  DropdownMenuItem<String>(value: 'personal', child: Text('Personal Leave')),
                                  DropdownMenuItem<String>(value: 'vacation', child: Text('Vacation')),
                                  DropdownMenuItem<String>(value: 'emergency', child: Text('Emergency Leave')),
                                  DropdownMenuItem<String>(value: 'compensatory', child: Text('Compensatory Leave')),
                                  DropdownMenuItem<String>(value: 'maternity', child: Text('Maternity Leave')),
                                  DropdownMenuItem<String>(value: 'paternity', child: Text('Paternity Leave')),
                                  DropdownMenuItem<String>(value: 'marriage', child: Text('Marriage Leave')),
                                  DropdownMenuItem<String>(value: 'funeral', child: Text('Funeral Leave')),
                                  DropdownMenuItem<String>(value: 'other', child: Text('Other')),
                                ],
                                onChanged: (String? v) => setState(() => _leaveType = v ?? ''),
                              ),

                              const SizedBox(height: 16),
                              // Date range
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: <Widget>[
                                        const _Label('Start Date'),
                                        const SizedBox(height: 8),
                                        _DateField(
                                          value: _startDate,
                                          onTap: () => _pickDate(isStart: true),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: <Widget>[
                                        const _Label('End Date'),
                                        const SizedBox(height: 8),
                                        _DateField(
                                          value: _endDate,
                                          onTap: () => _pickDate(isStart: false),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 16),
                              // Reason
                              const _Label('Reason'),
                              const SizedBox(height: 8),
                              _Input(
                                controller: _reasonCtrl,
                                hintText: 'Provide details for your leave request...',
                                minLines: 3,
                              ),

                              const SizedBox(height: 16),
                              // Upload Document (mock)
                              const _Label('Supporting Document (Optional)'),
                              const SizedBox(height: 8),
                              _DashedUpload(onTap: () {}),

                              const SizedBox(height: 16),
                              SizedBox(
                                height: 56,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _ngoGreen,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                  onPressed: _isSubmitting ? null : _submit,
                                  child: _isSubmitting
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                          ),
                                        )
                                      : const Text('Submit Request', style: TextStyle(fontWeight: FontWeight.w600)),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),
                        // Leave History
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: const <Widget>[
                            Text('Leave History', style: TextStyle(color: _textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
                            Text('View All', style: TextStyle(color: _ngoGreen, fontSize: 13, fontWeight: FontWeight.w600)),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Builder(
                          builder: (context) {
                            final String? uid = _auth.currentUser?.uid;
                            if (uid == null) {
                              return Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24.0),
                                  child: Text('Please log in to view leave history', style: TextStyle(color: _textSecondary)),
                                ),
                              );
                            }

                            return StreamBuilder<List<LeaveRequestModel>>(
                              stream: _leaveService.getLeaveRequestsStream(uid),
                              builder: (BuildContext context, AsyncSnapshot<List<LeaveRequestModel>> snapshot) {
                                // Show loading only on first connection attempt (initial load)
                                if (snapshot.connectionState == ConnectionState.waiting && 
                                    !snapshot.hasData && 
                                    !snapshot.hasError) {
                                  print('LeaveRequest StreamBuilder: Waiting for initial data...');
                                  return const Center(child: Padding(
                                    padding: EdgeInsets.all(24.0),
                                    child: CircularProgressIndicator(),
                                  ));
                                }

                                // Handle errors gracefully - show empty state instead of error
                                if (snapshot.hasError) {
                                  print('LeaveRequest StreamBuilder error: ${snapshot.error}');
                                  return Center(
                                    child: Padding(
                                      padding: const EdgeInsets.all(24.0),
                                      child: Text(
                                        'No leave requests available',
                                        style: TextStyle(color: _textSecondary),
                                      ),
                                    ),
                                  );
                                }

                                // Use empty list if no data - stream always emits a list (never null)
                                final List<LeaveRequestModel> allLeaves = snapshot.data ?? [];
                                print('LeaveRequest StreamBuilder: Displaying ${allLeaves.length} leave requests');

                            if (allLeaves.isEmpty) {
                              return const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(24.0),
                                  child: Text('No leave requests yet', style: TextStyle(color: _textSecondary)),
                                ),
                              );
                            }

                            // Display all leaves (UI sections can filter these lists)
                            // pendingLeaves, approvedLeaves, rejectedLeaves are available for use
                            return Column(
                              children: allLeaves.map((LeaveRequestModel leave) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: _Card(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.stretch,
                                      children: <Widget>[
                                        Row(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: <Widget>[
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: <Widget>[
                                                  Text(
                                                    _formatLeaveType(leave.leaveType),
                                                    style: const TextStyle(color: _textPrimary, fontSize: 14, fontWeight: FontWeight.w700),
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Row(
                                                    children: <Widget>[
                                                      const Icon(Icons.calendar_today, size: 14, color: _textSecondary),
                                                      const SizedBox(width: 6),
                                                      Text(leave.dateRange, style: const TextStyle(color: _textSecondary, fontSize: 12)),
                                                      const SizedBox(width: 6),
                                                      const Text('•', style: TextStyle(color: _textSecondary, fontSize: 12)),
                                                      const SizedBox(width: 6),
                                                      Text(
                                                        '${leave.totalDays} ${leave.totalDays == 1 ? 'day' : 'days'}',
                                                        style: const TextStyle(color: _textSecondary, fontSize: 12),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ),
                                            _StatusBadge(status: leave.status),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        Container(
                                          padding: const EdgeInsets.only(top: 8),
                                          decoration: const BoxDecoration(border: Border(top: BorderSide(color: _border))),
                                          child: Text(
                                            leave.status == 'rejected'
                                                ? 'Reason: ${leave.rejectionReason ?? 'Not specified'}'
                                                : leave.status == 'approved'
                                                    ? 'Approved by: ${leave.approvedBy ?? 'Admin'}'
                                                    : 'Pending approval',
                                            style: const TextStyle(color: _textSecondary, fontSize: 12),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                            );
                              },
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

          if (_showSuccess)
            Positioned.fill(
              child: Container(
                color: Colors.black.withValues(alpha: 0.4),
                alignment: Alignment.center,
                padding: const EdgeInsets.all(24),
                child: Container(
                  width: 360,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: const <BoxShadow>[BoxShadow(color: Color(0x33000000), blurRadius: 24, offset: Offset(0, 12))],
                  ),
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(color: _ngoGreen.withValues(alpha: 0.1), shape: BoxShape.circle),
                        alignment: Alignment.center,
                        child: Container(
                          width: 64,
                          height: 64,
                          decoration: const BoxDecoration(color: _ngoGreen, shape: BoxShape.circle),
                          alignment: Alignment.center,
                          child: const Icon(Icons.check_circle, color: Colors.white, size: 36),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text('Request Submitted!', style: TextStyle(color: _textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      const Text('Your leave request is pending approval', style: TextStyle(color: _textSecondary, fontSize: 13)),
                    ],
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

class _BalancePill extends StatelessWidget {
  const _BalancePill({required this.value, required this.label, required this.color});
  final String value;
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: LinearGradient(colors: <Color>[color.withValues(alpha: 0.1), Colors.white], begin: Alignment.topLeft, end: Alignment.bottomRight),
      ),
      child: Column(
        children: <Widget>[
          Text(value, style: TextStyle(color: color, fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Opacity(opacity: 0.8, child: Text(label, style: const TextStyle(color: _textSecondary, fontSize: 11))),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;
  @override
  Widget build(BuildContext context) {
    return Text(text, style: const TextStyle(fontWeight: FontWeight.w600, color: _textPrimary));
  }
}

class _Dropdown<T> extends StatelessWidget {
  const _Dropdown({required this.value, required this.items, required this.onChanged, this.hint});
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final void Function(T?) onChanged;
  final String? hint;
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: _neutralBg, borderRadius: BorderRadius.circular(12)),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: DropdownButton<T>(
        isExpanded: true,
        value: value,
        underline: const SizedBox.shrink(),
        borderRadius: BorderRadius.circular(12),
        hint: Text(hint ?? ''),
        items: items,
        onChanged: onChanged,
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({required this.value, required this.onTap});
  final DateTime? value;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 56,
        decoration: BoxDecoration(color: _neutralBg, borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.centerLeft,
        child: Text(value != null ? _formatDate(value!) : 'Select date', style: const TextStyle(color: _textPrimary)),
      ),
    );
  }

  static String _formatDate(DateTime d) {
    const List<String> months = <String>['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[d.month - 1]} ${d.day}, ${d.year}';
  }
}

class _DashedUpload extends StatelessWidget {
  const _DashedUpload({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _border, width: 2),
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const <Widget>[
            Icon(Icons.file_upload_outlined, color: _textSecondary, size: 20),
            SizedBox(width: 8),
            Text('Upload Document', style: TextStyle(color: _textSecondary)),
          ],
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});
  final String status;
  @override
  Widget build(BuildContext context) {
    switch (status) {
      case 'approved':
        return _Chip(text: 'Approved', bg: const Color(0x3316A34A), fg: _ngoGreen, icon: Icons.check_circle, iconColor: _ngoGreen);
      case 'pending':
        return _Chip(text: 'Pending', bg: const Color(0xFFFFF7D6), fg: Color(0xFFA16207), icon: Icons.access_time, iconColor: const Color(0xFFA16207));
      case 'rejected':
        return _Chip(text: 'Rejected', bg: const Color(0xFFFFE4E6), fg: Color(0xFFB91C1C), icon: Icons.cancel, iconColor: const Color(0xFFB91C1C));
      default:
        return const SizedBox.shrink();
    }
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.text, required this.bg, required this.fg, required this.icon, required this.iconColor});
  final String text;
  final Color bg;
  final Color fg;
  final IconData icon;
  final Color iconColor;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: iconColor),
          const SizedBox(width: 6),
          Text(text, style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 12)),
        ],
      ),
    );
  }
}

class _Input extends StatelessWidget {
  const _Input({required this.controller, this.hintText, this.minLines});
  final TextEditingController controller;
  final String? hintText;
  final int? minLines;
  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      minLines: minLines,
      maxLines: minLines != null ? null : 1,
      decoration: InputDecoration(
        hintText: hintText,
        filled: true,
        fillColor: _neutralBg,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      ),
    );
  }
}


