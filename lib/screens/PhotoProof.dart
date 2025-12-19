import 'package:flutter/material.dart';

// Top-level tokens used by helper widgets in this file
const Color _ngoGreen = Color(0xFF16A34A);
const Color _ngoBlue = Color(0xFF2563EB);
const Color _ngoOrange = Color(0xFFF59E0B);
const Color _textPrimary = Color(0xFF111827);
const Color _textSecondary = Color(0xFF6B7280);
const Color _neutralBg = Color(0xFFF3F4F6);
const Color _border = Color(0xFFE5E7EB);

class PhotoProofScreen extends StatefulWidget {
  const PhotoProofScreen({super.key, required this.onComplete, required this.onBack});

  final VoidCallback onComplete;
  final VoidCallback onBack;

  @override
  State<PhotoProofScreen> createState() => _PhotoProofScreenState();
}

class _PhotoProofScreenState extends State<PhotoProofScreen> {
  static const Color _ngoGreen = Color(0xFF16A34A);
  static const Color _ngoBlue = Color(0xFF2563EB);
  static const Color _ngoOrange = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFF111827);
  static const Color _textSecondary = Color(0xFF6B7280);
  static const Color _neutralBg = Color(0xFFF3F4F6);
  static const Color _border = Color(0xFFE5E7EB);

  final List<int> _photos = <int>[]; // placeholders
  final TextEditingController _captionCtrl = TextEditingController();
  bool _showSuccess = false;

  @override
  void dispose() {
    _captionCtrl.dispose();
    super.dispose();
  }

  void _addPhoto() {
    if (_photos.length < 6) {
      setState(() => _photos.add(_photos.length + 1));
    }
  }

  void _removePhoto(final int index) {
    setState(() => _photos.removeAt(index));
  }

  Future<void> _submit() async {
    setState(() => _showSuccess = true);
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    if (!mounted) return;
    widget.onComplete();
  }

  String get _currentTime {
    final DateTime now = DateTime.now();
    final String month = _monthAbbrev(now.month);
    final String day = now.day.toString();
    final String year = now.year.toString();
    final TimeOfDay t = TimeOfDay.now();
    final String hour = (t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod).toString();
    final String minute = t.minute.toString().padLeft(2, '0');
    final String ampm = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '$month $day, $year, $hour:$minute $ampm';
  }

  static String _monthAbbrev(final int m) {
    const List<String> months = <String>['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[m - 1];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _neutralBg,
      body: Stack(
        children: <Widget>[
          SafeArea(
            child: Column(
              children: <Widget>[
                // Header
                Container(
                  decoration: BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: _border))),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  child: Row(
                    children: <Widget>[
                      IconButton(onPressed: widget.onBack, icon: const Icon(Icons.close, color: _textPrimary)),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text('Photo Proof', style: TextStyle(color: _textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
                            SizedBox(height: 2),
                            Text('Document task completion', style: TextStyle(color: _textSecondary, fontSize: 12)),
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
                        // Upload Section
                        _Card(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              const Text('Upload Photos', style: TextStyle(color: _textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
                              const SizedBox(height: 12),
                              GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 3,
                                  mainAxisSpacing: 10,
                                  crossAxisSpacing: 10,
                                  childAspectRatio: 1,
                                ),
                                itemCount: _photos.length + (_photos.length < 6 ? (_photos.length < 5 ? 2 : 1) : 0),
                                itemBuilder: (BuildContext context, int i) {
                                  if (i < _photos.length) {
                                    return _PhotoTile(
                                      onRemove: () => _removePhoto(i),
                                      timeLabel: _currentTime,
                                    );
                                  }
                                  // Add buttons
                                  final bool firstAdd = i == _photos.length;
                                  return _AddTile(
                                    icon: firstAdd ? Icons.photo_camera : Icons.upload_file,
                                    label: firstAdd ? 'Camera' : 'Gallery',
                                    onTap: _addPhoto,
                                  );
                                },
                              ),
                              const SizedBox(height: 8),
                              Text('${_photos.length}/6 photos • GPS & timestamp auto-tagged', textAlign: TextAlign.center, style: const TextStyle(color: _textSecondary, fontSize: 12)),
                            ],
                          ),
                        ),

                        const SizedBox(height: 12),
                        // Caption
                        _Card(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              const Text('Add Caption (Optional)', style: TextStyle(color: _textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _captionCtrl,
                                minLines: 3,
                                maxLines: null,
                                decoration: InputDecoration(
                                  hintText: 'Add notes about the task completion...',
                                  filled: true,
                                  fillColor: _neutralBg,
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 12),
                        // Location info
                        Container(
                          decoration: BoxDecoration(
                            color: _ngoGreen.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: const <BoxShadow>[BoxShadow(color: Color(0x1F000000), blurRadius: 12, offset: Offset(0, 8))],
                          ),
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const <Widget>[
                              Icon(Icons.place, size: 20, color: _ngoGreen),
                              SizedBox(width: 8),
                              Expanded(
                                child: _LocationDetails(),
                              ),
                              Icon(Icons.check, size: 20, color: _ngoGreen),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),
                        SizedBox(
                          height: 56,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _photos.isEmpty ? _border : _ngoGreen,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: _photos.isEmpty ? null : _submit,
                            icon: const Icon(Icons.check, color: Colors.white),
                            label: Text('Submit Proof (${_photos.length} photos)', style: const TextStyle(fontWeight: FontWeight.w600)),
                          ),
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
                    children: const <Widget>[
                      _SuccessBadge(),
                      SizedBox(height: 12),
                      Text('Task Completed!', style: TextStyle(color: _textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
                      SizedBox(height: 4),
                      Text('Your proof has been submitted successfully', style: TextStyle(color: _textSecondary, fontSize: 13)),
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
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const <BoxShadow>[BoxShadow(color: Color(0x1F000000), blurRadius: 16, offset: Offset(0, 8))],
      ),
      padding: const EdgeInsets.all(16),
      child: child,
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({required this.onRemove, required this.timeLabel});
  final VoidCallback onRemove;
  final String timeLabel;
  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: const LinearGradient(colors: <Color>[Color(0xFFD1D5DB), Color(0xFF9CA3AF)], begin: Alignment.topLeft, end: Alignment.bottomRight),
          ),
          child: Stack(
            children: <Widget>[
              // placeholder image icon
              const Center(child: Icon(Icons.image_outlined, color: Colors.white70, size: 28)),
              // GPS & timestamp overlay
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: <Color>[Colors.black.withValues(alpha: 0.7), Colors.transparent],
                    ),
                    borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(12), bottomRight: Radius.circular(12)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const <Widget>[
                          Icon(Icons.place, size: 12, color: Colors.white),
                          SizedBox(width: 4),
                          Text('40.7128°N, 74.0060°W', style: TextStyle(color: Colors.white, fontSize: 10)),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Icon(Icons.access_time, size: 12, color: Colors.white),
                          const SizedBox(width: 4),
                          Text(timeLabel, style: const TextStyle(color: Colors.white, fontSize: 10)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Positioned(
          right: -8,
          top: -8,
          child: GestureDetector(
            onTap: onRemove,
            child: Container(
              width: 24,
              height: 24,
              decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle, boxShadow: <BoxShadow>[BoxShadow(color: Color(0x33000000), blurRadius: 10)]),
              alignment: Alignment.center,
              child: const Icon(Icons.close, size: 14, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _border, width: 2),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(icon, color: _textSecondary, size: 22),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(color: _textSecondary, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class _LocationDetails extends StatelessWidget {
  const _LocationDetails();
  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('Location Verified', style: TextStyle(color: _textPrimary, fontSize: 14, fontWeight: FontWeight.w700)),
        SizedBox(height: 4),
        Text('District 5, Zone A', style: TextStyle(color: _textSecondary, fontSize: 12)),
        SizedBox(height: 2),
        Text('Coordinates: 40.7128°N, 74.0060°W', style: TextStyle(color: _textSecondary, fontSize: 12)),
      ],
    );
  }
}

class _SuccessBadge extends StatelessWidget {
  const _SuccessBadge();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(color: _ngoGreen.withValues(alpha: 0.1), shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Container(
        width: 64,
        height: 64,
        decoration: const BoxDecoration(color: _ngoGreen, shape: BoxShape.circle),
        alignment: Alignment.center,
        child: const Icon(Icons.check, color: Colors.white, size: 36),
      ),
    );
  }
}


