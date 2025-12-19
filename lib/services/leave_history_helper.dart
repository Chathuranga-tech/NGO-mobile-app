import '../models/leave_model.dart';

/// LeaveHistoryHelper - Provides filtered leave lists for UI sections
/// 
/// This helper class separates leave requests by status for display
/// in Pending, Approved, and Rejected sections
class LeaveHistoryHelper {
  /// Filter leaves by status
  static List<LeaveRequestModel> filterByStatus(
    List<LeaveRequestModel> leaves,
    String status,
  ) {
    return leaves.where((leave) => leave.status == status).toList();
  }

  /// Get pending leaves
  static List<LeaveRequestModel> getPendingLeaves(List<LeaveRequestModel> leaves) {
    return filterByStatus(leaves, 'pending');
  }

  /// Get approved leaves
  static List<LeaveRequestModel> getApprovedLeaves(List<LeaveRequestModel> leaves) {
    return filterByStatus(leaves, 'approved');
  }

  /// Get rejected leaves
  static List<LeaveRequestModel> getRejectedLeaves(List<LeaveRequestModel> leaves) {
    return filterByStatus(leaves, 'rejected');
  }

  /// Get all filtered lists in a map
  /// Returns: {'pending': [...], 'approved': [...], 'rejected': [...]}
  static Map<String, List<LeaveRequestModel>> getAllFilteredLists(
    List<LeaveRequestModel> leaves,
  ) {
    return {
      'pending': getPendingLeaves(leaves),
      'approved': getApprovedLeaves(leaves),
      'rejected': getRejectedLeaves(leaves),
    };
  }
}

