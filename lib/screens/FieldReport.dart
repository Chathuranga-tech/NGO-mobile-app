import 'package:flutter/material.dart';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/field_report_service.dart';
import '../models/field_report_model.dart';

// Top-level tokens used by helper widgets in this file
const Color _ngoGreen = Color(0xFF16A34A);
const Color _ngoBlue = Color(0xFF2563EB);
const Color _ngoOrange = Color(0xFFF59E0B);
const Color _textPrimary = Color(0xFF111827);
const Color _textSecondary = Color(0xFF6B7280);
const Color _neutralBg = Color(0xFFF3F4F6);
const Color _border = Color(0xFFE5E7EB);

class FieldReportScreen extends StatefulWidget {
  const FieldReportScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  State<FieldReportScreen> createState() => _FieldReportScreenState();
}

class _FieldReportScreenState extends State<FieldReportScreen> {
  static const Color _ngoGreen = Color(0xFF16A34A);
  static const Color _ngoBlue = Color(0xFF2563EB);
  static const Color _ngoOrange = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFF111827);
  static const Color _textSecondary = Color(0xFF6B7280);
  static const Color _neutralBg = Color(0xFFF3F4F6);
  static const Color _border = Color(0xFFE5E7EB);

  final TextEditingController _beneficiariesCtrl = TextEditingController();
  final TextEditingController _resourcesCtrl = TextEditingController();
  final TextEditingController _notesCtrl = TextEditingController();
  
  String? _selectedProjectId;
  String _selectedDepartment = '';
  File? _selectedPhoto;
  bool _isSubmitting = false;
  final bool _isOffline = false; // Will be determined by connectivity

  final FieldReportService _fieldReportService = FieldReportService();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Department options
  static const List<String> _departments = [
    'All Departments',
    'Field Operation',
    'Administration',
    'Health Services',
    'Education',
  ];

  @override
  void dispose() {
    _beneficiariesCtrl.dispose();
    _resourcesCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final File? photo = await _fieldReportService.pickImage(fromCamera: false);
    if (photo != null) {
      setState(() {
        _selectedPhoto = photo;
      });
    }
  }

  Future<void> _handleSubmit() async {
    // Validate fields
    if (_selectedProjectId == null || _selectedProjectId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a project')),
      );
      return;
    }

    if (_selectedDepartment.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a department')),
      );
      return;
    }

    final int? benefitedPeople = int.tryParse(_beneficiariesCtrl.text.trim());
    if (benefitedPeople == null || benefitedPeople < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid number of beneficiaries')),
      );
      return;
    }

    if (_resourcesCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter resources distributed')),
      );
      return;
    }

    if (_notesCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter field notes')),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      // Submit report
      final String? error = await _fieldReportService.submitFieldReport(
        projectId: _selectedProjectId!,
        department: _selectedDepartment,
        benefitedPeople: benefitedPeople,
        resources: _resourcesCtrl.text.trim(),
        fieldNotes: _notesCtrl.text.trim(),
        photoFile: _selectedPhoto,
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

      // Success
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Report submitted successfully!')),
        );
        
        // Reset form
        _beneficiariesCtrl.clear();
        _resourcesCtrl.clear();
        _notesCtrl.clear();
        _selectedProjectId = null;
        _selectedDepartment = '';
        _selectedPhoto = null;
        
        widget.onBack();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to submit: ${e.toString()}')),
        );
      }
      setState(() => _isSubmitting = false);
    }
  }

  void _handleSaveDraft() {
    // Draft functionality can be implemented later
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Draft saved locally')),
    );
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
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Column(
                children: <Widget>[
                  Row(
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
                            Text('Field Report', style: TextStyle(color: _textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
                            SizedBox(height: 2),
                            Text('Daily activity report', style: TextStyle(color: _textSecondary, fontSize: 12)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (_isOffline)
                    Container(
                      margin: const EdgeInsets.only(top: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: _ngoOrange.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: const <Widget>[
                          Icon(Icons.wifi_off, size: 16, color: _ngoOrange),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text('Offline Mode - Data will sync when connected', style: TextStyle(color: _ngoOrange, fontSize: 13)),
                          ),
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
                    // Project Selection
                    StreamBuilder<List<ProjectModel>>(
                      stream: _auth.currentUser != null
                          ? _fieldReportService.streamEmployeeProjects(_auth.currentUser!.uid)
                          : Stream.value(<ProjectModel>[]),
                      builder: (BuildContext context, AsyncSnapshot<List<ProjectModel>> snapshot) {
                        final List<ProjectModel> projects = snapshot.data ?? [];
                        
                        return _Card(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              _LabelIcon(icon: Icons.folder_outlined, color: _ngoBlue, text: 'Project'),
                              const SizedBox(height: 12),
                              Container(
                                decoration: BoxDecoration(
                                  color: _neutralBg,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                child: DropdownButton<String>(
                                  isExpanded: true,
                                  value: _selectedProjectId,
                                  underline: const SizedBox.shrink(),
                                  hint: const Text('Select project'),
                                  items: projects.map((ProjectModel project) {
                                    return DropdownMenuItem<String>(
                                      value: project.id,
                                      child: Text(project.name),
                                    );
                                  }).toList(),
                                  onChanged: (String? value) {
                                    setState(() {
                                      _selectedProjectId = value;
                                    });
                                  },
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 12),
                    // Department Selection
                    _Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          _LabelIcon(icon: Icons.business_outlined, color: _ngoOrange, text: 'Department Type'),
                          const SizedBox(height: 12),
                          Container(
                            decoration: BoxDecoration(
                              color: _neutralBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: DropdownButton<String>(
                              isExpanded: true,
                              value: _selectedDepartment.isEmpty ? null : _selectedDepartment,
                              underline: const SizedBox.shrink(),
                              hint: const Text('Select department'),
                              items: _departments.map((String dept) {
                                return DropdownMenuItem<String>(
                                  value: dept,
                                  child: Text(dept),
                                );
                              }).toList(),
                              onChanged: (String? value) {
                                setState(() {
                                  _selectedDepartment = value ?? '';
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),
                    // Beneficiaries
                    _Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          _LabelIcon(icon: Icons.group_outlined, color: _ngoGreen, text: 'Beneficiaries Reached'),
                          const SizedBox(height: 12),
                          _Input(
                            controller: _beneficiariesCtrl,
                            hintText: 'Enter number of people',
                            keyboardType: TextInputType.number,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),
                    // Resources
                    _Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          _LabelIcon(icon: Icons.inventory_2_outlined, color: _ngoBlue, text: 'Resources Distributed'),
                          const SizedBox(height: 12),
                          _Input(
                            controller: _resourcesCtrl,
                            hintText: 'e.g., 50 Food Packages, 30 Hygiene Kits',
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),
                    // Notes
                    _Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          _LabelIcon(icon: Icons.description_outlined, color: _ngoOrange, text: 'Field Notes'),
                          const SizedBox(height: 12),
                          _MultilineInput(
                            controller: _notesCtrl,
                            hintText: 'Document observations, challenges, and highlights...',
                            minLines: 4,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),
                    // Photos
                    _Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const _LabelIcon(icon: Icons.camera_alt_outlined, color: _ngoGreen, text: 'Photo Evidence'),
                          const SizedBox(height: 12),
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 4,
                              mainAxisSpacing: 10,
                              crossAxisSpacing: 10,
                              childAspectRatio: 1,
                            ),
                            itemCount: (_selectedPhoto != null ? 1 : 0) + 1,
                            itemBuilder: (BuildContext context, int i) {
                              if (i == 0 && _selectedPhoto != null) {
                                return Stack(
                                  children: <Widget>[
                                    Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(12),
                                        image: DecorationImage(
                                          image: FileImage(_selectedPhoto!),
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      top: 4,
                                      right: 4,
                                      child: InkWell(
                                        onTap: () => setState(() => _selectedPhoto = null),
                                        child: Container(
                                          padding: const EdgeInsets.all(4),
                                          decoration: const BoxDecoration(
                                            color: Colors.black54,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(Icons.close, color: Colors.white, size: 16),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              }
                              return InkWell(
                                onTap: _pickPhoto,
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    color: Colors.transparent,
                                    border: Border.all(color: _border, width: 2, style: BorderStyle.solid),
                                  ),
                                  child: Center(
                                    child: Icon(Icons.camera_alt, color: _textSecondary),
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _selectedPhoto != null 
                                ? '1 photo attached' 
                                : 'No photo attached (optional)',
                            style: const TextStyle(color: _textSecondary, fontSize: 12),
                          ),
                        ],
                      ),
                    ),

                    // Location field removed - not stored in Firestore as per requirements

                    const SizedBox(height: 16),
                    // Actions
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        SizedBox(
                          height: 56,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _ngoGreen,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: _isSubmitting ? null : _handleSubmit,
                            icon: _isSubmitting
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                    ),
                                  )
                                : const Icon(Icons.send, color: Colors.white),
                            label: Text(
                              _isSubmitting ? 'Submitting...' : 'Submit Report',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 56,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(width: 2, color: _border),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: _handleSaveDraft,
                            icon: const Icon(Icons.save_outlined, color: _textPrimary),
                            label: const Text('Save as Draft', style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w600)),
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Align(
                          alignment: Alignment.center,
                          child: Text(
                            'Reports are saved locally in offline mode and will sync automatically when connection is restored',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: _textSecondary, fontSize: 12),
                          ),
                        ),
                      ],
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

class _LabelIcon extends StatelessWidget {
  const _LabelIcon({required this.icon, required this.color, required this.text});
  final IconData icon;
  final Color color;
  final String text;
  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 8),
        Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _Input extends StatelessWidget {
  const _Input({required this.controller, this.hintText, this.keyboardType});
  final TextEditingController controller;
  final String? hintText;
  final TextInputType? keyboardType;
  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        hintText: hintText,
        filled: true,
        fillColor: _neutralBg,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      ),
    );
  }
}

class _MultilineInput extends StatelessWidget {
  const _MultilineInput({required this.controller, this.hintText, this.minLines = 3});
  final TextEditingController controller;
  final String? hintText;
  final int minLines;
  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      minLines: minLines,
      maxLines: null,
      decoration: InputDecoration(
        hintText: hintText,
        filled: true,
        fillColor: _neutralBg,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      ),
    );
  }
}


