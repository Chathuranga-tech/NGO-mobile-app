import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:intl/intl.dart';
import 'dart:io';

/// AttendanceService - Handles GPS-based attendance check-in/out with Firestore
/// Includes live location sharing, check-out with selfie, and duration calculation
class AttendanceService {
  // Singleton instance
  static final AttendanceService _instance = AttendanceService._internal();
  factory AttendanceService() => _instance;
  AttendanceService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // Live location tracking
  Timer? _liveLocationTimer;
  String? _currentAttendanceId;
  bool _isLiveTracking = false;

  /// Request location permission
  Future<bool> _requestLocationPermission() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      serviceEnabled = await Geolocator.openLocationSettings();
      if (!serviceEnabled) {
        return false;
      }
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return false;
    }

    return true;
  }

  /// Get current GPS position
  Future<Position?> getCurrentPosition() async {
    try {
      final bool hasPermission = await _requestLocationPermission();
      if (!hasPermission) {
        return null;
      }

      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
    } catch (e) {
      return null;
    }
  }

  /// Reverse geocode coordinates to address string
  Future<String> getAddressFromCoordinates(double latitude, double longitude) async {
    try {
      final List<Placemark> placemarks = await placemarkFromCoordinates(latitude, longitude);
      if (placemarks.isNotEmpty) {
        final Placemark place = placemarks.first;
        final List<String> addressParts = <String>[];
        if (place.street != null && place.street!.isNotEmpty) {
          addressParts.add(place.street!);
        }
        if (place.subLocality != null && place.subLocality!.isNotEmpty) {
          addressParts.add(place.subLocality!);
        }
        if (place.locality != null && place.locality!.isNotEmpty) {
          addressParts.add(place.locality!);
        }
        if (place.administrativeArea != null && place.administrativeArea!.isNotEmpty) {
          addressParts.add(place.administrativeArea!);
        }
        return addressParts.isNotEmpty ? addressParts.join(', ') : '$latitude, $longitude';
      }
      return '$latitude, $longitude';
    } catch (e) {
      return '$latitude, $longitude';
    }
  }

  /// Get today's attendance document ID (deterministic or query)
  Future<String?> getTodayAttendanceId(String employeeId) async {
    try {
      final String today = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final String docId = '${employeeId}_$today';
      
      // Try to get by deterministic ID first
      final DocumentSnapshot doc = await _firestore.collection('attendance').doc(docId).get();
      if (doc.exists) {
        return docId;
      }

      // Fallback: query by employeeId and date
      final QuerySnapshot snapshot = await _firestore
          .collection('attendance')
          .where('employeeId', isEqualTo: employeeId)
          .where('date', isEqualTo: today)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        return snapshot.docs.first.id;
      }

      return null;
    } catch (e) {
      return null;
    }
  }

  /// Get today's attendance document
  Future<DocumentSnapshot?> getTodayAttendance(String employeeId) async {
    try {
      final String? docId = await getTodayAttendanceId(employeeId);
      if (docId == null) return null;
      return await _firestore.collection('attendance').doc(docId).get();
    } catch (e) {
      return null;
    }
  }

  /// Check if employee already checked in today
  Future<bool> hasCheckedInToday(String employeeId) async {
    final DocumentSnapshot? doc = await getTodayAttendance(employeeId);
    if (doc == null || !doc.exists) return false;
    
    final Map<String, dynamic>? data = doc.data() as Map<String, dynamic>?;
    return data?['checkIn'] != null;
  }

  /// Check if employee can check out (must have checked in today)
  Future<bool> canCheckOut(String employeeId) async {
    final DocumentSnapshot? doc = await getTodayAttendance(employeeId);
    if (doc == null || !doc.exists) return false;
    
    final Map<String, dynamic>? data = doc.data() as Map<String, dynamic>?;
    final bool hasCheckIn = data?['checkIn'] != null;
    final bool hasCheckOut = data?['checkOut'] != null;
    
    return hasCheckIn && !hasCheckOut;
  }

  /// Submit attendance check-in with GPS and address
  /// Returns attendance document ID on success, null on failure
  Future<String?> checkIn({
    required String employeeId,
    required String employeeName,
  }) async {
    try {
      // Check if already checked in today
      final bool alreadyCheckedIn = await hasCheckedInToday(employeeId);
      if (alreadyCheckedIn) {
        return null; // Already checked in
      }

      // Get GPS location
      final Position? position = await getCurrentPosition();
      if (position == null) {
        return null; // Location unavailable
      }

      // Get address from coordinates
      final String address = await getAddressFromCoordinates(
        position.latitude,
        position.longitude,
      );

      // Get current date and time
      final DateTime now = DateTime.now();
      final String date = DateFormat('yyyy-MM-dd').format(now);
      final String time = DateFormat('HH:mm').format(now);

      // Use deterministic document ID
      final String docId = '${employeeId}_$date';

      // Create attendance record with new structure
      final Map<String, dynamic> attendanceData = {
        'employeeId': employeeId,
        'employeeName': employeeName,
        'date': date,
        'status': 'pending',
        'checkIn': {
          'time': time,
          'ts': FieldValue.serverTimestamp(),
          'latitude': position.latitude,
          'longitude': position.longitude,
          'address': address,
        },
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // Save to Firestore (use set with merge to handle race conditions)
      await _firestore.collection('attendance').doc(docId).set(
        attendanceData,
        SetOptions(merge: true),
      );

      // Start live location tracking
      _currentAttendanceId = docId;
      startLiveLocationTracking(docId, employeeId);

      return docId;
    } catch (e) {
      return null;
    }
  }

  /// Start periodic live location updates
  void startLiveLocationTracking(String attendanceId, String employeeId) {
    if (_isLiveTracking) return;

    _isLiveTracking = true;
    _currentAttendanceId = attendanceId;

    // Update location every 30 seconds
    _liveLocationTimer = Timer.periodic(const Duration(seconds: 30), (Timer timer) async {
      if (!_isLiveTracking) {
        timer.cancel();
        return;
      }

      try {
        final Position? position = await getCurrentPosition();
        if (position != null) {
          final String address = await getAddressFromCoordinates(
            position.latitude,
            position.longitude,
          );

          await _firestore
              .collection('attendance')
              .doc(attendanceId)
              .collection('liveLocations')
              .add({
            'latitude': position.latitude,
            'longitude': position.longitude,
            'address': address,
            'ts': FieldValue.serverTimestamp(),
          });
        }
      } catch (e) {
        // Silently fail - don't interrupt tracking
      }
    });
  }

  /// Stop live location tracking
  void stopLiveLocationTracking() {
    _isLiveTracking = false;
    _liveLocationTimer?.cancel();
    _liveLocationTimer = null;
    _currentAttendanceId = null;
  }

  /// Upload selfie image to Firebase Storage
  Future<String?> uploadSelfie(File imageFile, String employeeId, String date) async {
    try {
      final String fileName = 'checkout_${employeeId}_${date}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final Reference ref = _storage.ref().child('attendance_selfies/$fileName');

      await ref.putFile(imageFile);
      final String downloadUrl = await ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      return null;
    }
  }

  /// Submit check-out with GPS, address, and optional selfie
  /// Returns null on success, error message on failure
  Future<String?> checkOut({
    required String employeeId,
    File? selfieFile,
  }) async {
    try {
      // Check if can check out
      final bool canCheckOutToday = await canCheckOut(employeeId);
      if (!canCheckOutToday) {
        return 'You must check in before checking out';
      }

      // Get today's attendance document
      final String? attendanceId = await getTodayAttendanceId(employeeId);
      if (attendanceId == null) {
        return 'No check-in found for today';
      }

      final DocumentSnapshot attendanceDoc = await _firestore
          .collection('attendance')
          .doc(attendanceId)
          .get();

      if (!attendanceDoc.exists) {
        return 'Attendance record not found';
      }

      final Map<String, dynamic>? data = attendanceDoc.data() as Map<String, dynamic>?;
      final Map<String, dynamic>? checkInData = data?['checkIn'] as Map<String, dynamic>?;

      if (checkInData == null) {
        return 'Check-in data not found';
      }

      // Get GPS location for check-out
      final Position? position = await getCurrentPosition();
      if (position == null) {
        return 'Unable to get location. Please enable location services.';
      }

      // Get address from coordinates
      final String address = await getAddressFromCoordinates(
        position.latitude,
        position.longitude,
      );

      // Upload selfie if provided
      String? selfieUrl;
      bool selfieUploadError = false;
      String? selfieErrorMsg;

      if (selfieFile != null) {
        try {
          final String date = DateFormat('yyyy-MM-dd').format(DateTime.now());
          selfieUrl = await uploadSelfie(selfieFile, employeeId, date);
          if (selfieUrl == null) {
            selfieUploadError = true;
            selfieErrorMsg = 'Failed to upload selfie';
          }
        } catch (e) {
          selfieUploadError = true;
          selfieErrorMsg = e.toString();
        }
      }

      // Get check-in timestamp
      final Timestamp? checkInTs = checkInData['ts'] as Timestamp?;
      final DateTime checkInTime = checkInTs?.toDate() ?? DateTime.now();
      final DateTime checkOutTime = DateTime.now();

      // Calculate duration in hours
      final Duration duration = checkOutTime.difference(checkInTime);
      final double durationHours = duration.inMinutes / 60.0;

      // Determine if short duration (< 8 hours)
      final bool shortDuration = durationHours < 8.0;

      // Get current time
      final String time = DateFormat('HH:mm').format(checkOutTime);

      // Create check-out object
      final Map<String, dynamic> checkOutData = {
        'time': time,
        'ts': FieldValue.serverTimestamp(),
        'latitude': position.latitude,
        'longitude': position.longitude,
        'address': address,
        'shortDuration': shortDuration,
        'approved': null,
        if (selfieUrl != null) 'selfieUrl': selfieUrl,
        if (selfieUploadError) 'selfieUploadError': true,
        if (selfieErrorMsg != null) 'selfieErrorMsg': selfieErrorMsg,
      };

      // Update attendance document
      await _firestore.collection('attendance').doc(attendanceId).update({
        'checkOut': checkOutData,
        'durationHours': durationHours,
        'status': 'pending_checkout',
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Stop live location tracking
      stopLiveLocationTracking();

      return null; // Success
    } catch (e) {
      return 'Failed to check out: ${e.toString()}';
    }
  }

  /// Get attendance records for an employee (recent history)
  /// Query without orderBy to avoid index requirement - sort in memory instead
  Stream<List<Map<String, dynamic>>> getAttendanceHistory(String employeeId, {int limit = 30}) {
    // Validate employeeId
    if (employeeId.isEmpty) {
      print('AttendanceService: employeeId is empty, returning empty stream');
      return Stream.value(<Map<String, dynamic>>[]);
    }

    print('AttendanceService: Starting stream for employeeId: $employeeId');

    try {
      return _firestore
          .collection('attendance')
          .where('employeeId', isEqualTo: employeeId)
          .snapshots()
          .map((QuerySnapshot snapshot) {
        print('AttendanceService: Received ${snapshot.docs.length} attendance records for employeeId: $employeeId');
        
        final List<Map<String, dynamic>> records = snapshot.docs.map((DocumentSnapshot doc) {
          final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
          return {
            'id': doc.id,
            ...data,
          };
        }).toList();
        
        // Sort manually by date descending (newest first)
        records.sort((a, b) {
          final String dateA = a['date'] as String? ?? '';
          final String dateB = b['date'] as String? ?? '';
          return dateB.compareTo(dateA); // Descending order
        });
        
        // Apply limit after sorting
        final List<Map<String, dynamic>> limitedRecords = records.take(limit).toList();
        
        print('AttendanceService: Successfully parsed and sorted ${limitedRecords.length} attendance records');
        return limitedRecords;
      }).handleError((error) {
        print('AttendanceService: Error in stream: $error');
        
        // Handle permission errors gracefully
        if (error.toString().contains('permission-denied')) {
          print('AttendanceService: Permission denied - Check Firestore security rules for /attendance collection');
          print('AttendanceService: Required rule: allow read: if request.auth != null && request.auth.uid == resource.data.employeeId;');
        } else if (error.toString().contains('index')) {
          print('AttendanceService: Index error (should not happen without orderBy): $error');
        } else {
          print('AttendanceService: Unknown error: $error');
        }
        
        // Return empty list on error to prevent crashes
        return <Map<String, dynamic>>[];
      });
    } catch (e) {
      print('AttendanceService: Exception creating stream: $e');
      return Stream.value(<Map<String, dynamic>>[]);
    }
  }

  /// Get attendance statistics for an employee
  Future<Map<String, int>> getAttendanceStats(String employeeId) async {
    try {
      final DateTime now = DateTime.now();
      final DateTime startOfMonth = DateTime(now.year, now.month, 1);
      final String startDate = DateFormat('yyyy-MM-dd').format(startOfMonth);
      
      final QuerySnapshot snapshot = await _firestore
          .collection('attendance')
          .where('employeeId', isEqualTo: employeeId)
          .where('date', isGreaterThanOrEqualTo: startDate)
          .get();

      int present = 0;
      int absent = 0;
      int late = 0;

      for (final doc in snapshot.docs) {
        final Map<String, dynamic>? data = doc.data() as Map<String, dynamic>?;
        final String status = data?['status'] as String? ?? 'pending';
        
        if (status == 'approved') {
          present++;
        } else if (status == 'rejected') {
          absent++;
        } else if (status == 'pending' || status == 'pending_checkout') {
          // Count pending as present for now (will be updated by admin)
          present++;
        }
      }

      final int total = present + absent + late;
      final int percentage = total > 0 ? ((present / total) * 100).round() : 0;

      return {
        'present': present,
        'absent': absent,
        'late': late,
        'percentage': percentage,
      };
    } catch (e) {
      return {
        'present': 0,
        'absent': 0,
        'late': 0,
        'percentage': 0,
      };
    }
  }

  /// Get today's attendance status
  Future<Map<String, dynamic>?> getTodayStatus(String employeeId) async {
    try {
      final DocumentSnapshot? doc = await getTodayAttendance(employeeId);
      if (doc == null || !doc.exists) {
        return {
          'hasCheckIn': false,
          'hasCheckOut': false,
          'status': null,
        };
      }

      final Map<String, dynamic>? data = doc.data() as Map<String, dynamic>?;
      return {
        'hasCheckIn': data?['checkIn'] != null,
        'hasCheckOut': data?['checkOut'] != null,
        'status': data?['status'] as String?,
        'checkInTime': (data?['checkIn'] as Map<String, dynamic>?)?['time'] as String?,
        'checkOutTime': (data?['checkOut'] as Map<String, dynamic>?)?['time'] as String?,
        'durationHours': data?['durationHours'] as double?,
      };
    } catch (e) {
      return null;
    }
  }

  /// Stream of approved attendance records for employee
  /// Queries attendance where employeeId == uid and status == "approved"
  /// Returns a stream that always emits (never null) - emits empty list if no records or on error
  Stream<List<Map<String, dynamic>>> getApprovedAttendanceStream(String employeeId) {
    // Validate employeeId
    if (employeeId.isEmpty) {
      print('AttendanceService: employeeId is empty for getApprovedAttendanceStream, returning empty stream');
      return Stream.value(<Map<String, dynamic>>[]);
    }

    print('AttendanceService: Starting approved attendance stream for employeeId: $employeeId');
    print('AttendanceService: Query: collection("attendance").where("employeeId", isEqualTo: "$employeeId").where("status", isEqualTo: "approved")');

    try {
      // Use StreamController to ensure stream always emits, even on error
      final StreamController<List<Map<String, dynamic>>> controller = StreamController<List<Map<String, dynamic>>>.broadcast();
      
      // Start listening to Firestore
      final StreamSubscription<QuerySnapshot> subscription = _firestore
          .collection('attendance')
          .where('employeeId', isEqualTo: employeeId)
          .where('status', isEqualTo: 'approved')
          .snapshots()
          .listen(
            (QuerySnapshot snapshot) {
              try {
                print('AttendanceService: Received ${snapshot.docs.length} approved attendance records for employeeId: $employeeId');
                
                final List<Map<String, dynamic>> records = snapshot.docs.map((DocumentSnapshot doc) {
                  final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
                  return {
                    'id': doc.id,
                    ...data,
                  };
                }).toList();
                
                // Sort manually by date descending (newest first)
                records.sort((a, b) {
                  final String dateA = a['date'] as String? ?? '';
                  final String dateB = b['date'] as String? ?? '';
                  return dateB.compareTo(dateA); // Descending order
                });
                
                print('AttendanceService: Successfully parsed and sorted ${records.length} approved attendance records');
                controller.add(records);
              } catch (e) {
                print('AttendanceService: ERROR processing approved attendance snapshot: $e');
                controller.add(<Map<String, dynamic>>[]); // Emit empty list on error
              }
            },
            onError: (error, stackTrace) {
              print('AttendanceService: ERROR in getApprovedAttendanceStream: $error');
              print('AttendanceService: Stack trace: $stackTrace');
              
              // Handle permission errors
              if (error.toString().contains('permission-denied')) {
                print('AttendanceService: PERMISSION DENIED - Check Firestore security rules for /attendance collection');
              }
              
              // Emit empty list on error to keep stream alive
              controller.add(<Map<String, dynamic>>[]);
            },
          );
      
      // Clean up subscription when stream is closed
      controller.onCancel = () {
        subscription.cancel();
      };
      
      return controller.stream;
    } catch (e) {
      print('AttendanceService: EXCEPTION creating getApprovedAttendanceStream: $e');
      // Return a stream that emits empty list immediately
      return Stream.value(<Map<String, dynamic>>[]);
    }
  }

  /// Get count of present days (attendanceType="present") for current month
  /// Returns a stream that always emits (never null) - emits 0 if no records or on error
  Stream<int> getPresentCountThisMonth(String employeeId) {
    if (employeeId.isEmpty) {
      print('AttendanceService: employeeId is empty for getPresentCountThisMonth, returning 0');
      return Stream.value(0);
    }

    print('AttendanceService: Starting present count stream for current month, employeeId: $employeeId');

    try {
      // Use StreamController to ensure stream always emits, even on error
      final StreamController<int> controller = StreamController<int>.broadcast();
      
      // Get current month date range
      final DateTime now = DateTime.now();
      final DateTime startOfMonth = DateTime(now.year, now.month, 1);
      final String startDate = DateFormat('yyyy-MM-dd').format(startOfMonth);
      
      // Start listening to Firestore
      final StreamSubscription<QuerySnapshot> subscription = _firestore
          .collection('attendance')
          .where('employeeId', isEqualTo: employeeId)
          .where('status', isEqualTo: 'approved')
          .snapshots()
          .listen(
            (QuerySnapshot snapshot) {
              try {
                int presentCount = 0;
                
                for (final doc in snapshot.docs) {
                  final Map<String, dynamic>? data = doc.data() as Map<String, dynamic>?;
                  final String? dateStr = data?['date'] as String?;
                  final String? attendanceType = data?['attendanceType'] as String?;
                  
                  // Check if date is in current month and attendanceType is "present"
                  if (dateStr != null && 
                      dateStr.compareTo(startDate) >= 0 && 
                      attendanceType == 'present') {
                    presentCount++;
                  }
                }
                
                print('AttendanceService: Present count this month: $presentCount for employeeId: $employeeId');
                controller.add(presentCount);
              } catch (e) {
                print('AttendanceService: ERROR processing present count snapshot: $e');
                controller.add(0); // Emit 0 on error
              }
            },
            onError: (error, stackTrace) {
              print('AttendanceService: ERROR in getPresentCountThisMonth: $error');
              print('AttendanceService: Stack trace: $stackTrace');
              
              // Emit 0 on error to keep stream alive
              controller.add(0);
            },
          );
      
      // Clean up subscription when stream is closed
      controller.onCancel = () {
        subscription.cancel();
      };
      
      return controller.stream;
    } catch (e) {
      print('AttendanceService: EXCEPTION creating getPresentCountThisMonth: $e');
      // Return a stream that emits 0 immediately
      return Stream.value(0);
    }
  }
}
