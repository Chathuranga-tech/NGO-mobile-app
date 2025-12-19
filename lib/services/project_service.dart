// project_service.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/project_model.dart';

/// Service for managing employee projects with real-time Firestore listeners
class ProjectService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Get real-time stream of projects assigned to employee
  /// Listens to: employees/<uid>/projects
  /// Ordered by assignedAt descending (newest first), or by createdAt if assignedAt is missing
  Stream<List<ProjectModel>> getProjects(String currentUserId) {
    // Query without orderBy to avoid index issues, then sort manually
    // This ensures the stream always works even if assignedAt field is missing
    return _getProjectsWithoutOrderBy(currentUserId);
  }

  /// Fallback: Get projects without orderBy (in case assignedAt field is missing)
  Stream<List<ProjectModel>> _getProjectsWithoutOrderBy(String currentUserId) {
    try {
      return _db
          .collection('employees')
          .doc(currentUserId)
          .collection('projects')
          .snapshots()
          .map((QuerySnapshot snapshot) {
        final List<ProjectModel> projects = snapshot.docs
            .map((DocumentSnapshot doc) {
              try {
                return ProjectModel.fromDoc(doc);
              } catch (e) {
                print('Error parsing project document ${doc.id}: $e');
                return null;
              }
            })
            .where((ProjectModel? p) => p != null)
            .cast<ProjectModel>()
            .toList();
        
        // Sort manually by assignedAt if available, otherwise by createdAt
        projects.sort((a, b) {
          if (a.assignedAt != null && b.assignedAt != null) {
            return b.assignedAt!.compareTo(a.assignedAt!); // descending
          } else if (a.createdAt != null && b.createdAt != null) {
            return b.createdAt!.compareTo(a.createdAt!); // descending
          }
          return 0;
        });
        
        return projects;
      }).handleError((error) {
        // Handle permission errors gracefully
        if (error.toString().contains('permission-denied')) {
          print('Permission denied: Employee may not have access to projects. Check Firestore security rules.');
        } else {
          print('Error fetching projects without orderBy: $error');
        }
        // Return empty list on error to prevent crashes
        return <ProjectModel>[];
      });
    } catch (e) {
      // If everything fails, return a stream that emits empty list
      print('Critical error in _getProjectsWithoutOrderBy: $e');
      return Stream.value(<ProjectModel>[]);
    }
  }

  /// Update project status
  /// Updates both:
  /// 1. employees/<uid>/projects/<projectId>.status
  /// 2. projectAssignments/<projectId>.status
  Future<void> updateProjectStatus(
    String uid,
    String projectId,
    String newStatus,
  ) async {
    try {
      final batch = _db.batch();

      // Update in employees/<uid>/projects/<projectId>
      final employeeProjectRef = _db
          .collection('employees')
          .doc(uid)
          .collection('projects')
          .doc(projectId);

      final updateData = <String, dynamic>{
        'status': newStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (newStatus == 'completed') {
        updateData['completedAt'] = FieldValue.serverTimestamp();
      } else if (newStatus == 'in_progress') {
        // Clear completedAt if status changes from completed
        updateData['completedAt'] = null;
      }

      batch.update(employeeProjectRef, updateData);

      // Also update projectAssignments/<projectId> summary
      final projectAssignmentRef = _db.collection('projectAssignments').doc(projectId);
      batch.update(projectAssignmentRef, {
        'status': newStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();
    } catch (e) {
      print('Error updating project status: $e');
      rethrow;
    }
  }

  /// Fetch single project by ID
  Future<ProjectModel?> getProject(String uid, String projectId) async {
    try {
      final doc = await _db
          .collection('employees')
          .doc(uid)
          .collection('projects')
          .doc(projectId)
          .get();
      
      if (!doc.exists) return null;
      return ProjectModel.fromDoc(doc);
    } catch (e) {
      print('Error fetching project: $e');
      return null;
    }
  }
}

