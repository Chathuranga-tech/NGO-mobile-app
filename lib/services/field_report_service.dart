import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import '../models/field_report_model.dart';

/// FieldReportService - Handles field report operations in Firestore
class FieldReportService {
  // Singleton instance
  static final FieldReportService _instance = FieldReportService._internal();
  factory FieldReportService() => _instance;
  FieldReportService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _imagePicker = ImagePicker();

  /// Upload photo to Firebase Storage
  /// Returns download URL on success, null on failure
  Future<String?> uploadPhoto(File imageFile, String reportId) async {
    try {
      final String? uid = _auth.currentUser?.uid;
      if (uid == null) {
        return null;
      }

      // Create storage reference
      final Reference ref = _storage
          .ref()
          .child('field_reports')
          .child(uid)
          .child('$reportId.jpg');

      // Upload file
      final UploadTask uploadTask = ref.putFile(imageFile);
      final TaskSnapshot snapshot = await uploadTask;

      // Get download URL
      final String downloadUrl = await snapshot.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      print('Error uploading photo: $e');
      return null;
    }
  }

  /// Pick image from gallery or camera
  Future<File?> pickImage({bool fromCamera = false}) async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: fromCamera ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 85,
      );

      if (image == null) {
        return null;
      }

      return File(image.path);
    } catch (e) {
      print('Error picking image: $e');
      return null;
    }
  }

  /// Submit a new field report
  /// Returns null on success, error message string on failure
  Future<String?> submitFieldReport({
    required String projectId,
    required String department,
    required int benefitedPeople,
    required String resources,
    required String fieldNotes,
    File? photoFile,
  }) async {
    try {
      final User? user = _auth.currentUser;
      if (user == null) {
        return 'User not logged in';
      }

      // Verify project is assigned to employee
      final DocumentSnapshot projectDoc = await _firestore
          .collection('projects')
          .doc(projectId)
          .get();

      if (!projectDoc.exists) {
        return 'Project not found';
      }

      final ProjectModel project = ProjectModel.fromFirestore(projectDoc);
      if (!project.isAssignedTo(user.uid)) {
        return 'You are not assigned to this project';
      }

      // Get employee name
      final DocumentSnapshot employeeDoc = await _firestore
          .collection('employees')
          .doc(user.uid)
          .get();

      if (!employeeDoc.exists) {
        return 'Employee profile not found';
      }

      final Map<String, dynamic>? employeeData = employeeDoc.data() as Map<String, dynamic>?;
      final String employeeName = employeeData?['fullName'] ?? 
                                  employeeData?['name'] ?? 
                                  'Employee';

      // Create report document first (to get ID for photo upload)
      final DocumentReference reportRef = _firestore
          .collection('fieldReports')
          .doc();

      String? photoUrl;

      // Upload photo if provided
      if (photoFile != null) {
        photoUrl = await uploadPhoto(photoFile, reportRef.id);
        // Continue even if photo upload fails
      }

      // Create report data
      final Map<String, dynamic> reportData = {
        'employeeId': user.uid,
        'employeeName': employeeName,
        'projectId': projectId,
        'department': department,
        'benefitedPeople': benefitedPeople,
        'resources': resources.trim(),
        'fieldNotes': fieldNotes.trim(),
        if (photoUrl != null) 'photoUrl': photoUrl,
        'status': 'submitted',
        'createdAt': FieldValue.serverTimestamp(),
      };

      // Save to Firestore
      await reportRef.set(reportData);

      return null; // Success
    } catch (e) {
      return 'Failed to submit report: ${e.toString()}';
    }
  }

  /// Get projects assigned to current employee
  /// Returns list of ProjectModel
  Future<List<ProjectModel>> getEmployeeProjects(String uid) async {
    try {
      final QuerySnapshot snapshot = await _firestore
          .collection('projects')
          .where('assignedEmployees', arrayContains: uid)
          .where('status', isEqualTo: 'in_process')
          .get();

      return snapshot.docs
          .map((DocumentSnapshot doc) => ProjectModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Stream projects assigned to current employee (real-time)
  Stream<List<ProjectModel>> streamEmployeeProjects(String uid) {
    return _firestore
        .collection('projects')
        .where('assignedEmployees', arrayContains: uid)
        .where('status', isEqualTo: 'in_process')
        .snapshots()
        .map((QuerySnapshot snapshot) {
      return snapshot.docs
          .map((DocumentSnapshot doc) => ProjectModel.fromFirestore(doc))
          .toList();
    });
  }

  /// Mark project as completed
  /// Returns null on success, error message string on failure
  Future<String?> markProjectCompleted(String projectId) async {
    try {
      final User? user = _auth.currentUser;
      if (user == null) {
        return 'User not logged in';
      }

      // Verify project is assigned to employee
      final DocumentSnapshot projectDoc = await _firestore
          .collection('projects')
          .doc(projectId)
          .get();

      if (!projectDoc.exists) {
        return 'Project not found';
      }

      final ProjectModel project = ProjectModel.fromFirestore(projectDoc);
      if (!project.isAssignedTo(user.uid)) {
        return 'You are not assigned to this project';
      }

      // Update project status
      await _firestore
          .collection('projects')
          .doc(projectId)
          .update({
        'status': 'completed',
        'completedAt': FieldValue.serverTimestamp(),
      });

      return null; // Success
    } catch (e) {
      return 'Failed to complete project: ${e.toString()}';
    }
  }

  /// Stream field reports for current employee
  Stream<List<FieldReportModel>> streamEmployeeReports(String uid) {
    return _firestore
        .collection('fieldReports')
        .where('employeeId', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((QuerySnapshot snapshot) {
      return snapshot.docs
          .map((DocumentSnapshot doc) => FieldReportModel.fromFirestore(doc))
          .toList();
    });
  }

  /// Get field reports by project
  Stream<List<FieldReportModel>> streamReportsByProject(String projectId) {
    return _firestore
        .collection('fieldReports')
        .where('projectId', isEqualTo: projectId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((QuerySnapshot snapshot) {
      return snapshot.docs
          .map((DocumentSnapshot doc) => FieldReportModel.fromFirestore(doc))
          .toList();
    });
  }
}

