import 'package:flutter/material.dart';

class DesignSystemScreen extends StatelessWidget {
  const DesignSystemScreen({super.key});

  // Color tokens approximating CSS variables
  static const Color _ngoGreen = Color(0xFF16A34A);
  static const Color _ngoBlue = Color(0xFF2563EB);
  static const Color _ngoOrange = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFF111827);
  static const Color _textSecondary = Color(0xFF6B7280);
  static const Color _neutralBg = Color(0xFFF3F4F6);
  static const Color _border = Color(0xFFE5E7EB);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _neutralBg,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            // Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[_ngoGreen, _ngoBlue],
                ),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Design System',
                    style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
                  ),
                  SizedBox(height: 6),
                  Opacity(
                    opacity: 0.8,
                    child: Text(
                      'NGO Employee App Components & Guidelines',
                      style: TextStyle(color: Colors.white, fontSize: 13),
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
                    // Color Palette
                    _SectionTitle('Color Palette'),
                    _Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          _Muted('Primary Colors'),
                          const SizedBox(height: 12),
                          Row(
                            children: const <Widget>[
                              Expanded(child: _ColorSwatchBlock(color: _ngoGreen, name: 'Green', hex: '#2DAF6A')),
                              SizedBox(width: 12),
                              Expanded(child: _ColorSwatchBlock(color: _ngoBlue, name: 'Blue', hex: '#1E88E5')),
                              SizedBox(width: 12),
                              Expanded(child: _ColorSwatchBlock(color: _ngoOrange, name: 'Orange', hex: '#FF8A00')),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _Muted('Neutral & Text'),
                          const SizedBox(height: 12),
                          Row(
                            children: const <Widget>[
                              Expanded(child: _NeutralSwatchBlock(bg: _neutralBg, name: 'Background', hex: '#F6F8FA')),
                              SizedBox(width: 12),
                              Expanded(child: _ColorSwatchBlock(color: _textPrimary, name: 'Text', hex: '#111827')),
                              SizedBox(width: 12),
                              Expanded(child: _ColorSwatchBlock(color: _textSecondary, name: 'Secondary', hex: '#6B7280')),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.only(top: 12),
                            decoration: const BoxDecoration(
                              border: Border(top: BorderSide(color: _border)),
                            ),
                            child: const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                _Code('CSS Tokens:'),
                                SizedBox(height: 4),
                                _Code('--color-primary: #2DAF6A;\n--color-secondary: #1E88E5;\n--color-accent: #FF8A00;', color: _ngoGreen),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),
                    // Typography
                    _SectionTitle('Typography'),
                    _Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const <Widget>[
                          _TypographySample(
                            title: 'Heading 1 - Inter 32px Semibold',
                            style: TextStyle(fontSize: 32, fontWeight: FontWeight.w600, color: _textPrimary),
                            code: _Code("--font-base: 'Inter', sans-serif"),
                          ),
                          SizedBox(height: 12),
                          _TypographySample(
                            title: 'Heading 2 - Inter 24px Semibold',
                            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: _textPrimary),
                          ),
                          SizedBox(height: 12),
                          _TypographySample(
                            title: 'Heading 3 - Inter 20px Semibold',
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: _textPrimary),
                          ),
                          SizedBox(height: 12),
                          _TypographySample(
                            title: 'Heading 4 - Inter 16px Medium',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _textPrimary),
                          ),
                          SizedBox(height: 12),
                          _TypographySample(
                            title: 'Body Text - Inter 16px Regular',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w400, color: _textPrimary),
                            subtitle: Text('Secondary Text - Inter 14px Regular', style: TextStyle(fontSize: 14, color: _textSecondary)),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),
                    // Spacing Grid
                    _SectionTitle('Spacing Grid (8pt System)'),
                    _Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Column(
                            children: <int>[8, 16, 24, 32, 40, 48].map((int size) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 6),
                                child: Row(
                                  children: <Widget>[
                                    Container(
                                      height: 32,
                                      width: size.toDouble(),
                                      decoration: BoxDecoration(
                                        color: _ngoGreen.withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: _ngoGreen, width: 2),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Text('$size px (${size ~/ 8}x)', style: const TextStyle(color: _textPrimary, fontSize: 14)),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.only(top: 12),
                            decoration: const BoxDecoration(
                              border: Border(top: BorderSide(color: _border)),
                            ),
                            child: const _Code('--spacing-unit: 8px'),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),
                    // Buttons
                    _SectionTitle('Buttons'),
                    _Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          _Muted('Primary'),
                          const SizedBox(height: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              SizedBox(
                                height: 64,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _ngoGreen,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                  onPressed: () {},
                                  child: const Text('Large Button', style: TextStyle(fontWeight: FontWeight.w600)),
                                ),
                              ),
                              const SizedBox(height: 8),
                              SizedBox(
                                height: 56,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _ngoGreen,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                  onPressed: () {},
                                  child: const Text('Medium Button', style: TextStyle(fontWeight: FontWeight.w600)),
                                ),
                              ),
                              const SizedBox(height: 8),
                              SizedBox(
                                height: 48,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _ngoGreen,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                  onPressed: () {},
                                  child: const Text('Small Button', style: TextStyle(fontWeight: FontWeight.w600)),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _Muted('Secondary'),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 56,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _ngoBlue,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              onPressed: () {},
                              child: const Text('Secondary Button', style: TextStyle(fontWeight: FontWeight.w600)),
                            ),
                          ),
                          const SizedBox(height: 16),
                          _Muted('Outline'),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 56,
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(width: 2, color: _border),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              onPressed: () {},
                              child: const Text('Outline Button', style: TextStyle(fontWeight: FontWeight.w600, color: _textPrimary)),
                            ),
                          ),
                          const SizedBox(height: 16),
                          _Muted('Disabled'),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 56,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _border,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              onPressed: null,
                              child: const Text('Disabled Button', style: TextStyle(fontWeight: FontWeight.w600, color: _textSecondary)),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),
                    // Inputs
                    _SectionTitle('Input Fields'),
                    _Card(
                      child: Column(
                        children: <Widget>[
                          TextField(
                            decoration: InputDecoration(
                              hintText: 'Default Input',
                              filled: true,
                              fillColor: _neutralBg,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            decoration: InputDecoration(
                              hintText: 'Focused Input',
                              filled: true,
                              fillColor: _neutralBg,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: _ngoGreen, width: 2),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: _ngoGreen, width: 2),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            decoration: InputDecoration(
                              hintText: 'Error State',
                              filled: true,
                              fillColor: const Color(0xFFFFF1F2),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: Color(0xFFEF4444), width: 2),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: Color(0xFFEF4444), width: 2),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.only(top: 12),
                            alignment: Alignment.centerLeft,
                            decoration: const BoxDecoration(
                              border: Border(top: BorderSide(color: _border)),
                            ),
                            child: const _Code('--radius-input: 8px'),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),
                    // Cards
                    _SectionTitle('Cards'),
                    Column(
                      children: const <Widget>[
                        _Card(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text('Default Card', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                              SizedBox(height: 6),
                              _Muted('16px border radius, subtle shadow'),
                            ],
                          ),
                        ),
                        SizedBox(height: 12),
                        _Card(
                          elevation: 24,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text('Elevated Card', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                              SizedBox(height: 6),
                              _Muted('16px border radius, elevated shadow'),
                            ],
                          ),
                        ),
                        SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: _Code('--radius-card: 16px'),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),
                    // Badges
                    _SectionTitle('Status Badges'),
                    _Card(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: const <Widget>[
                          _Badge(text: 'Approved', bg: Color(0x3316A34A), fg: _ngoGreen),
                          _Badge(text: 'Pending', bg: Color(0xFFFFF7D6), fg: Color(0xFFA16207)),
                          _Badge(text: 'Rejected', bg: Color(0xFFFFE4E6), fg: Color(0xFFB91C1C)),
                          _Badge(text: 'In Progress', bg: Color(0x332563EB), fg: _ngoBlue),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),
                    // Other Components
                    _SectionTitle('Other Components'),
                    _Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          _Muted('Avatar'),
                          const SizedBox(height: 8),
                          Row(
                            children: const <Widget>[
                              _Avatar(initials: 'SA', bg: _ngoGreen),
                              SizedBox(width: 12),
                              _Avatar(initials: 'MC', bg: _ngoBlue, size: 64),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _Muted('Toggle Switch'),
                          const SizedBox(height: 8),
                          Row(
                            children: <Widget>[
                              Switch(value: false, onChanged: (_) {}),
                              const SizedBox(width: 12),
                              Switch(value: true, activeColor: _ngoGreen, onChanged: (_) {}),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _Muted('Map Pins'),
                          const SizedBox(height: 8),
                          Row(
                            children: const <Widget>[
                              _Pin(bg: _ngoGreen, icon: Icons.place),
                              SizedBox(width: 12),
                              _Pin(bg: _ngoOrange, icon: Icons.place),
                              SizedBox(width: 12),
                              _Pin(bg: _ngoBlue, icon: Icons.check_circle),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),
                    // Accessibility
                    _SectionTitle('Accessibility Guidelines'),
                    _Card(
                      child: Column(
                        children: const <Widget>[
                          _A11yItem(
                            title: 'Color Contrast',
                            subtitle: 'All text meets WCAG 2.1 AA standards (4.5:1 minimum)',
                          ),
                          SizedBox(height: 8),
                          _A11yItem(
                            title: 'Touch Targets',
                            subtitle: 'Minimum 44x44px for all interactive elements',
                          ),
                          SizedBox(height: 8),
                          _A11yItem(
                            title: 'Font Sizing',
                            subtitle: 'Base font size 16px, scalable for accessibility',
                          ),
                        ],
                      ),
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

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(text, style: const TextStyle(color: DesignSystemScreen._textPrimary, fontSize: 20, fontWeight: FontWeight.w700)),
    );
  }
}

class _Muted extends StatelessWidget {
  const _Muted(this.text);
  final String text;
  @override
  Widget build(BuildContext context) {
    return Text(text, style: const TextStyle(color: DesignSystemScreen._textSecondary, fontSize: 13));
  }
}

class _Code extends StatelessWidget {
  const _Code(this.code, {this.color});
  final String code;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    return Text(
      code,
      style: TextStyle(
        fontFamily: 'monospace',
        fontSize: 12,
        color: color ?? DesignSystemScreen._textSecondary,
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.elevation = 12});
  final Widget child;
  final double elevation;
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: const Color(0x1F000000),
            blurRadius: elevation,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: child,
    );
  }
}

class _ColorSwatchBlock extends StatelessWidget {
  const _ColorSwatchBlock({required this.color, required this.name, required this.hex});
  final Color color;
  final String name;
  final String hex;
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(height: 64, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12))),
        const SizedBox(height: 8),
        Text(name, style: const TextStyle(fontSize: 12, color: DesignSystemScreen._textPrimary)),
        const SizedBox(height: 2),
        Text(hex, style: const TextStyle(fontSize: 12, color: DesignSystemScreen._textSecondary)),
      ],
    );
  }
}

class _NeutralSwatchBlock extends StatelessWidget {
  const _NeutralSwatchBlock({required this.bg, required this.name, required this.hex});
  final Color bg;
  final String name;
  final String hex;
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          height: 64,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: DesignSystemScreen._border, width: 2),
          ),
        ),
        const SizedBox(height: 8),
        Text(name, style: const TextStyle(fontSize: 12, color: DesignSystemScreen._textPrimary)),
        const SizedBox(height: 2),
        Text(hex, style: const TextStyle(fontSize: 12, color: DesignSystemScreen._textSecondary)),
      ],
    );
  }
}

class _TypographySample extends StatelessWidget {
  const _TypographySample({required this.title, required this.style, this.code, this.subtitle});
  final String title;
  final TextStyle style;
  final Widget? code;
  final Widget? subtitle;
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(title, style: style),
        if (code != null) ...<Widget>[const SizedBox(height: 4), code!],
        if (subtitle != null) ...<Widget>[const SizedBox(height: 4), subtitle!],
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text, required this.bg, required this.fg});
  final String text;
  final Color bg;
  final Color fg;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(text, style: TextStyle(color: fg, fontWeight: FontWeight.w600, fontSize: 12)),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.initials, required this.bg, this.size = 48});
  final String initials;
  final Color bg;
  final double size;
  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: bg,
      child: Text(
        initials,
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _Pin extends StatelessWidget {
  const _Pin({required this.bg, required this.icon});
  final Color bg;
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle, boxShadow: const <BoxShadow>[
        BoxShadow(color: Color(0x33000000), blurRadius: 12, offset: Offset(0, 6)),
      ]),
      alignment: Alignment.center,
      child: const Icon(Icons.place, color: Colors.white, size: 22),
    );
  }
}

class _A11yItem extends StatelessWidget {
  const _A11yItem({required this.title, required this.subtitle});
  final String title;
  final String subtitle;
  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Icon(Icons.check_circle, color: DesignSystemScreen._ngoGreen, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: DesignSystemScreen._textPrimary)),
              const SizedBox(height: 2),
              Text(subtitle, style: const TextStyle(fontSize: 13, color: DesignSystemScreen._textSecondary)),
            ],
          ),
        ),
      ],
    );
  }
}


