import 'dart:async';
import 'package:flutter/material.dart';
import 'package:location/location.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
// Top-level tokens used by helper widgets in this file
const Color _ngoGreen = Color(0xFF16A34A);
const Color _ngoBlue = Color(0xFF2563EB);
const Color _ngoOrange = Color(0xFFF59E0B);
const Color _textPrimary = Color(0xFF111827);
const Color _textSecondary = Color(0xFF6B7280);
const Color _border = Color(0xFFE5E7EB);

class LocationTrackingScreen extends StatefulWidget {
  const LocationTrackingScreen({super.key});

  @override
  State<LocationTrackingScreen> createState() => _LocationTrackingScreenState();
}

class _LocationTrackingScreenState extends State<LocationTrackingScreen> {
  static const Color _ngoGreen = Color(0xFF16A34A);
  static const Color _ngoBlue = Color(0xFF2563EB);
  static const Color _ngoOrange = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFF111827);
  static const Color _textSecondary = Color(0xFF6B7280);
  static const Color _border = Color(0xFFE5E7EB);

  bool _showEmployeeSheet = false;
  
  // GPS Tracking state
  final Location _location = Location();
  bool _isTracking = false;
  StreamSubscription<LocationData>? _locationSubscription;
  double? _currentLatitude;
  double? _currentLongitude;
  bool _isLoading = false;
  String? _errorMessage;
  
  @override
  void initState() {
    super.initState();
    _checkInitialPermission();
  }
  
  @override
  void dispose() {
    _locationSubscription?.cancel();
    super.dispose();
  }
  
  /// Check location permission on init
  Future<void> _checkInitialPermission() async {
    final bool serviceEnabled = await _location.serviceEnabled();
    if (!serviceEnabled) {
      final bool serviceRequested = await _location.requestService();
      if (!serviceRequested) {
        setState(() {
          _errorMessage = 'Location services are disabled';
        });
        return;
      }
    }
  }
  
  /// Request location permission
  Future<bool> _requestLocationPermission() async {
    // Check if location service is enabled
    bool serviceEnabled = await _location.serviceEnabled();
    if (!serviceEnabled) {
      serviceEnabled = await _location.requestService();
      if (!serviceEnabled) {
        setState(() {
          _errorMessage = 'Location services are disabled. Please enable them in settings.';
        });
        return false;
      }
    }
    
    // Check permission status
    PermissionStatus permissionGranted = await _location.hasPermission();
    
    // Handle different permission states
    if (permissionGranted == PermissionStatus.denied) {
      permissionGranted = await _location.requestPermission();
      if (permissionGranted != PermissionStatus.granted && 
          permissionGranted != PermissionStatus.grantedLimited) {
        setState(() {
          _errorMessage = 'Location permission is denied. Please grant permission in settings.';
        });
        return false;
      }
    }
    
    if (permissionGranted == PermissionStatus.deniedForever) {
      setState(() {
        _errorMessage = 'Location permission is permanently denied. Please enable it in app settings.';
      });
      return false;
    }
    
    // Permission is granted or grantedLimited (both work for tracking)
    if (permissionGranted == PermissionStatus.granted || 
        permissionGranted == PermissionStatus.grantedLimited) {
      return true;
    }
    
    return false;
  }
  
  /// Start real-time GPS tracking
  Future<void> _startTracking() async {
    if (_isTracking) return;
    
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    
    // Request permission
    final bool hasPermission = await _requestLocationPermission();
    if (!hasPermission) {
      setState(() {
        _isLoading = false;
      });
      return;
    }
    
    try {
      // Get current location first
      LocationData currentLocation = await _location.getLocation();
      _currentLatitude = currentLocation.latitude;
      _currentLongitude = currentLocation.longitude;
      
      // Get employee ID
      final String? employeeId = FirebaseAuth.instance.currentUser?.uid;
      if (employeeId == null) {
        setState(() {
          _errorMessage = 'User not logged in';
          _isLoading = false;
        });
        return;
      }
      
      // Update Firestore with initial location
      await _updateFirestoreLocation(
        employeeId: employeeId,
        latitude: _currentLatitude!,
        longitude: _currentLongitude!,
        isTracking: true,
      );
      
      // Start listening to location changes
      _locationSubscription = _location.onLocationChanged.listen(
        (LocationData locationData) async {
          if (locationData.latitude != null && locationData.longitude != null) {
            setState(() {
              _currentLatitude = locationData.latitude;
              _currentLongitude = locationData.longitude;
            });
            
            // Update Firestore in real-time
            await _updateFirestoreLocation(
              employeeId: employeeId,
              latitude: locationData.latitude!,
              longitude: locationData.longitude!,
              isTracking: true,
            );
          }
        },
        onError: (error) {
          setState(() {
            _errorMessage = 'Error getting location: $error';
          });
        },
      );
      
      setState(() {
        _isTracking = true;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Error starting tracking: $e';
        _isLoading = false;
      });
    }
  }
  
  /// Stop GPS tracking
  Future<void> _stopTracking() async {
    if (!_isTracking) return;
    
    setState(() {
      _isLoading = true;
    });
    
    try {
      // Cancel location stream
      await _locationSubscription?.cancel();
      _locationSubscription = null;
      
      // Get employee ID
      final String? employeeId = FirebaseAuth.instance.currentUser?.uid;
      if (employeeId != null) {
        // Update Firestore to set isTracking = false
        await FirebaseFirestore.instance
            .collection('locations')
            .doc(employeeId)
            .set({
          'latitude': _currentLatitude,
          'longitude': _currentLongitude,
          'isTracking': false,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      
      setState(() {
        _isTracking = false;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Error stopping tracking: $e';
        _isLoading = false;
      });
    }
  }
  
  /// Update Firestore with location data
  Future<void> _updateFirestoreLocation({
    required String employeeId,
    required double latitude,
    required double longitude,
    required bool isTracking,
  }) async {
    try {
      await FirebaseFirestore.instance
          .collection('locations')
          .doc(employeeId)
          .set({
        'latitude': latitude,
        'longitude': longitude,
        'isTracking': isTracking,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Error updating location: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: Stack(
          children: <Widget>[
            // Map view (simulated)
            Positioned.fill(
              child: Container(
                padding: const EdgeInsets.only(top: 72),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[Color(0xFFEFFBF3), Color(0xFFE8F0FE)],
                  ),
                ),
                child: Stack(
                  children: <Widget>[
                    // Grid background
                    Positioned.fill(child: CustomPaint(painter: _GridPainter())),
                    // Route polyline (approximation)
                    Positioned.fill(child: CustomPaint(painter: _RoutePainter(color: _ngoBlue.withValues(alpha: 0.6)))),

                    // Task pin (orange) with badge
                    Positioned(
                      top: MediaQuery.of(context).size.height * 0.25,
                      left: MediaQuery.of(context).size.width * 0.25,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: <Widget>[
                          _RoundPin(bg: _ngoOrange, icon: Icons.place, showShadow: true),
                          Positioned(
                            right: -6,
                            top: -6,
                            child: Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: _ngoOrange, width: 2)),
                              alignment: Alignment.center,
                              child: const Text('!', style: TextStyle(color: _ngoOrange, fontWeight: FontWeight.w700, fontSize: 12)),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Current location pin (green) with pulse - only show if tracking
                    if (_isTracking && _currentLatitude != null && _currentLongitude != null)
                      Positioned(
                        top: MediaQuery.of(context).size.height * 0.5,
                        left: MediaQuery.of(context).size.width * 0.5,
                        child: GestureDetector(
                          onTap: () => setState(() => _showEmployeeSheet = true),
                          child: SizedBox(
                            width: 48,
                            height: 48,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: <Widget>[
                                Positioned(
                                  left: -16,
                                  top: -16,
                                  right: -16,
                                  bottom: -16,
                                  child: _Pulse(color: _ngoGreen.withValues(alpha: 0.2)),
                                ),
                                Container(
                                  decoration: BoxDecoration(color: _ngoGreen, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 4), boxShadow: const <BoxShadow>[BoxShadow(color: Colors.black26, blurRadius: 16, offset: Offset(0, 8))]),
                                  child: const Icon(Icons.person, color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                    // Other task pin (blue)
                    Positioned(
                      bottom: MediaQuery.of(context).size.height * 0.33,
                      right: MediaQuery.of(context).size.width * 0.25,
                      child: _RoundPin(bg: _ngoBlue, icon: Icons.place, showShadow: true),
                    ),

                    // Center on Me button
                    Positioned(
                      right: 24,
                      bottom: 96,
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: const <BoxShadow>[BoxShadow(color: Color(0x33000000), blurRadius: 18, offset: Offset(0, 10))]),
                        child: IconButton(
                          icon: const Icon(Icons.navigation, color: _ngoGreen),
                          onPressed: () {},
                        ),
                      ),
                    ),

                    // Start/Stop Tracking button
                    Positioned(
                      left: 24,
                      bottom: 24,
                      right: 24,
                      child: _isLoading
                          ? const Center(child: CircularProgressIndicator())
                          : ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _isTracking ? Colors.red : _ngoGreen,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                elevation: 4,
                              ),
                              onPressed: _isTracking ? _stopTracking : _startTracking,
                              icon: Icon(_isTracking ? Icons.stop : Icons.play_arrow),
                              label: Text(
                                _isTracking ? 'Stop Tracking' : 'Start Tracking',
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                              ),
                            ),
                    ),

                    // Info card
                    Positioned(
                      top: 48,
                      left: 24,
                      right: 24,
                      child: _Card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: _isTracking ? _ngoGreen : _textSecondary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        _isTracking ? 'Tracking Active' : 'Tracking Inactive',
                                        style: const TextStyle(color: _textPrimary, fontSize: 14),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _isTracking && _currentLatitude != null && _currentLongitude != null
                                            ? 'Lat: ${_currentLatitude!.toStringAsFixed(6)}, Lng: ${_currentLongitude!.toStringAsFixed(6)}'
                                            : 'Press Start Tracking to begin',
                                        style: const TextStyle(color: _textSecondary, fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  _isTracking ? Icons.location_on : Icons.location_off,
                                  color: _isTracking ? _ngoGreen : _textSecondary,
                                  size: 18,
                                ),
                              ],
                            ),
                            if (_errorMessage != null) ...[
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.red.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: <Widget>[
                                    const Icon(Icons.error_outline, color: Colors.red, size: 16),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _errorMessage!,
                                        style: const TextStyle(color: Colors.red, fontSize: 12),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Header
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                decoration: BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: _border))),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Live Location', style: TextStyle(color: _textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
                    SizedBox(height: 2),
                    Text('Real-time field tracking', style: TextStyle(color: _textSecondary, fontSize: 12)),
                  ],
                ),
              ),
            ),

            // Bottom sheet overlay
            if (_showEmployeeSheet)
              Positioned.fill(
                child: GestureDetector(
                  onTap: () => setState(() => _showEmployeeSheet = false),
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.2),
                    child: GestureDetector(
                      onTap: () {},
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Container(
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24)),
                            boxShadow: <BoxShadow>[BoxShadow(color: Color(0x33000000), blurRadius: 24, offset: Offset(0, -8))],
                          ),
                          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  _Avatar(initials: 'SA', size: 56, bg: _ngoGreen),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: const <Widget>[
                                        Text('Sarah Anderson', style: TextStyle(color: _textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
                                        SizedBox(height: 4),
                                        Text('Field Coordinator', style: TextStyle(color: _textSecondary, fontSize: 13)),
                                        SizedBox(height: 8),
                                        _StatusRow(),
                                      ],
                                    ),
                                  ),
                                  IconButton(onPressed: () => setState(() => _showEmployeeSheet = false), icon: const Icon(Icons.close, color: _textSecondary)),
                                ],
                              ),
                              const SizedBox(height: 12),
                              const _InfoRow(label: 'Current Task', value: 'Health Survey'),
                              const Divider(height: 20, color: _border),
                              const _InfoRow(label: 'Check-in Time', value: '9:05 AM'),
                              const Divider(height: 20, color: _border),
                              const _InfoRow(label: 'Distance Covered', value: '3.2 km'),
                              const SizedBox(height: 16),
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        side: const BorderSide(width: 2, color: _border),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      ),
                                      onPressed: () {},
                                      icon: const Icon(Icons.phone, color: _textPrimary),
                                      label: const Text('Call', style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w600)),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: _ngoGreen,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      ),
                                      onPressed: () {},
                                      icon: const Icon(Icons.navigation, color: Colors.white),
                                      label: const Text('Follow', style: TextStyle(fontWeight: FontWeight.w600)),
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
              ),
          ],
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = Colors.black.withValues(alpha: 0.2)
      ..strokeWidth = 0.5;
    const double step = 40;
    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RoutePainter extends CustomPainter {
  _RoutePainter({required this.color});
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final Path path = Path()
      ..moveTo(size.width * 0.26, size.height * 0.36)
      ..quadraticBezierTo(size.width * 0.38, size.height * 0.42, size.width * 0.51, size.height * 0.38)
      ..quadraticBezierTo(size.width * 0.64, size.height * 0.34, size.width * 0.72, size.height * 0.47);
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RoundPin extends StatelessWidget {
  const _RoundPin({required this.bg, required this.icon, this.showShadow = false});
  final Color bg;
  final IconData icon;
  final bool showShadow;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        boxShadow: showShadow ? const <BoxShadow>[BoxShadow(color: Color(0x33000000), blurRadius: 14, offset: Offset(0, 8))] : null,
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: Colors.white, size: 22),
    );
  }
}

class _Pulse extends StatefulWidget {
  const _Pulse({required this.color});
  final Color color;
  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (BuildContext context, Widget? child) {
        final double t = _controller.value;
        return Transform.scale(
          scale: 1 + t * 0.6,
          child: Container(
            decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
          ),
        );
      },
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
        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const <BoxShadow>[BoxShadow(color: Color(0x1F000000), blurRadius: 16, offset: Offset(0, 8))],
      ),
      padding: const EdgeInsets.all(12),
      child: child,
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.initials, required this.size, required this.bg});
  final String initials;
  final double size;
  final Color bg;
  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: bg,
      child: Text(initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow();
  @override
  Widget build(BuildContext context) {
    return Row(
      children: const <Widget>[
        _Badge(text: 'Active', color: _ngoGreen),
        SizedBox(width: 8),
        Icon(Icons.place, size: 14, color: _textSecondary),
        SizedBox(width: 4),
        Text('District 5, Zone A', style: TextStyle(color: _textSecondary, fontSize: 12)),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text, required this.color});
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
      child: Text(text, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Text(label, style: const TextStyle(color: _textSecondary, fontSize: 13)),
        Text(value, style: const TextStyle(color: _textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
      ],
    );
  }
}


