import 'package:flutter/material.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onComplete});

  final VoidCallback onComplete;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const Color _ngoGreen = Color(0xFF16A34A);
  static const Color _ngoBlue = Color(0xFF2563EB);
  static const Color _ngoOrange = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFF111827);
  static const Color _textSecondary = Color(0xFF6B7280);
  static const Color _border = Color(0xFFE5E7EB);

  int _currentSlide = 0;

  late final List<_Slide> _slides = <_Slide>[
    const _Slide(
      icon: Icons.favorite,
      color: _ngoGreen,
      image: 'https://images.unsplash.com/photo-1758599668125-e154250f24bd?auto=format&w=1080&q=80',
      title: 'Making Impact Together',
      description: 'Track your contributions and see the difference you make in communities around the world.',
    ),
    const _Slide(
      icon: Icons.groups,
      color: _ngoBlue,
      image: 'https://images.unsplash.com/photo-1612850702148-5ce6dcc7ce4c?auto=format&w=1080&q=80',
      title: 'Collaborate Seamlessly',
      description: 'Stay connected with your team, share updates, and coordinate field operations in real-time.',
    ),
    const _Slide(
      icon: Icons.place,
      color: _ngoOrange,
      image: 'https://images.unsplash.com/photo-1638526970908-b18e32b0bc42?auto=format&w=1080&q=80',
      title: 'Field-Ready Tools',
      description: 'Access GPS tracking, offline reporting, and instant photo documentation wherever your mission takes you.',
    ),
  ];

  void _handleNext() {
    if (_currentSlide < _slides.length - 1) {
      setState(() => _currentSlide += 1);
    } else {
      widget.onComplete();
    }
  }

  void _handleSkip() {
    widget.onComplete();
  }

  @override
  Widget build(BuildContext context) {
    final _Slide slide = _slides[_currentSlide];
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            // Image section ~55%
            Expanded(
              flex: 11,
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: <Color>[Color(0xFFF3F4F6), Colors.white],
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: Opacity(
                      opacity: 0.9,
                      child: Image.network(
                        slide.image,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(color: Colors.grey[200]),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: <Color>[Colors.white, Colors.transparent, Colors.transparent],
                          stops: <double>[0.0, 0.5, 1.0],
                        ),
                      ),
                    ),
                  ),
                  // Icon badge
                  Center(
                    child: Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        color: slide.color,
                        shape: BoxShape.circle,
                        boxShadow: const <BoxShadow>[BoxShadow(color: Color(0x33000000), blurRadius: 20, offset: Offset(0, 10))],
                      ),
                      alignment: Alignment.center,
                      child: Icon(slide.icon, color: Colors.white, size: 48),
                    ),
                  ),
                ],
              ),
            ),

            // Content
            Expanded(
              flex: 9,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    // Dots
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List<Widget>.generate(_slides.length, (int i) {
                        final bool active = i == _currentSlide;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          height: 8,
                          width: active ? 32 : 8,
                          decoration: BoxDecoration(
                            color: active ? slide.color : _border,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 24),
                    // Text
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Text(
                            slide.title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: _textPrimary, fontSize: 24, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            slide.description,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: _textSecondary, fontSize: 14, height: 1.4),
                          ),
                        ],
                      ),
                    ),
                    // Buttons
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        SizedBox(
                          height: 56,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: slide.color,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: _handleNext,
                            icon: const Icon(Icons.chevron_right, color: Colors.white),
                            label: Text(_currentSlide < _slides.length - 1 ? 'Next' : 'Get Started', style: const TextStyle(fontWeight: FontWeight.w600)),
                          ),
                        ),
                        if (_currentSlide < _slides.length - 1) ...<Widget>[
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: _handleSkip,
                            child: const Text('Skip', style: TextStyle(color: _textSecondary)),
                          ),
                        ],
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

class _Slide {
  const _Slide({required this.icon, required this.color, required this.image, required this.title, required this.description});
  final IconData icon;
  final Color color;
  final String image;
  final String title;
  final String description;
}


