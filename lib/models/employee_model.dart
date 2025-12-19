import 'package:cloud_firestore/cloud_firestore.dart';

/// EmployeeModel - Represents an employee profile in Firestore
/// Matches the structure created by the admin panel
class EmployeeModel {
  final String uid;
  final String employeeId;
  final String fullName; // Admin uses 'fullName', we'll also support 'name' for backward compatibility
  final String email;
  final String phone;
  final String? address;
  final String? idProof;
  final String? emergencyContact;
  final String? designation;
  final String? employmentType;
  final String? workLocation;
  final String? status;
  final DateTime? joinDate;
  final List<String> skills;
  final DateTime createdAt;

  EmployeeModel({
    required this.uid,
    required this.employeeId,
    required this.fullName,
    required this.email,
    required this.phone,
    this.address,
    this.idProof,
    this.emergencyContact,
    this.designation,
    this.employmentType,
    this.workLocation,
    this.status,
    this.joinDate,
    this.skills = const [],
    required this.createdAt,
  });

  /// Get name (supports both 'fullName' and 'name' fields for compatibility)
  String get name => fullName;

  /// Get role/designation (for backward compatibility)
  String get role => designation ?? 'employee';

  /// Create EmployeeModel from Firestore document
  factory EmployeeModel.fromFirestore(DocumentSnapshot doc) {
    final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    
    // Support both 'fullName' (admin) and 'name' (self-registration) fields
    final String name = data['fullName'] as String? ?? 
                       data['name'] as String? ?? 
                       '';
    
    // Parse skills array
    final List<String> skillsList = [];
    if (data['skills'] != null) {
      if (data['skills'] is List) {
        skillsList.addAll((data['skills'] as List).map((e) => e.toString()));
      }
    }
    
    return EmployeeModel(
      uid: data['uid'] as String? ?? doc.id,
      employeeId: data['employeeId'] as String? ?? '',
      fullName: name,
      email: data['email'] as String? ?? '',
      phone: data['phone'] as String? ?? '',
      address: data['address'] as String?,
      idProof: data['idProof'] as String?,
      emergencyContact: data['emergencyContact'] as String?,
      designation: data['designation'] as String?,
      employmentType: data['employmentType'] as String?,
      workLocation: data['workLocation'] as String?,
      status: data['status'] as String?,
      joinDate: (data['joinDate'] as Timestamp?)?.toDate(),
      skills: skillsList,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  /// Convert EmployeeModel to Map for Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'uid': uid,
      'employeeId': employeeId,
      'fullName': fullName,
      'email': email,
      'phone': phone,
      if (address != null) 'address': address,
      if (idProof != null) 'idProof': idProof,
      if (emergencyContact != null) 'emergencyContact': emergencyContact,
      if (designation != null) 'designation': designation,
      if (employmentType != null) 'employmentType': employmentType,
      if (workLocation != null) 'workLocation': workLocation,
      if (status != null) 'status': status,
      if (joinDate != null) 'joinDate': Timestamp.fromDate(joinDate!),
      'skills': skills,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  /// Create a copy with updated fields
  EmployeeModel copyWith({
    String? uid,
    String? employeeId,
    String? fullName,
    String? email,
    String? phone,
    String? address,
    String? idProof,
    String? emergencyContact,
    String? designation,
    String? employmentType,
    String? workLocation,
    String? status,
    DateTime? joinDate,
    List<String>? skills,
    DateTime? createdAt,
  }) {
    return EmployeeModel(
      uid: uid ?? this.uid,
      employeeId: employeeId ?? this.employeeId,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      idProof: idProof ?? this.idProof,
      emergencyContact: emergencyContact ?? this.emergencyContact,
      designation: designation ?? this.designation,
      employmentType: employmentType ?? this.employmentType,
      workLocation: workLocation ?? this.workLocation,
      status: status ?? this.status,
      joinDate: joinDate ?? this.joinDate,
      skills: skills ?? this.skills,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

