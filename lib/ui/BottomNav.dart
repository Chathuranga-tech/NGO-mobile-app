import 'package:flutter/material.dart';

class BottomNav extends StatelessWidget {
  const BottomNav({super.key, required this.activeTab, required this.onTabChange});

  final String activeTab;
  final void Function(String tab) onTabChange;

  static const Color _ngoGreen = Color(0xFF16A34A);
  static const Color _textSecondary = Color(0xFF6B7280);
  static const Color _border = Color(0xFFE5E7EB);

  @override
  Widget build(BuildContext context) {
    final List<_TabItem> tabs = <_TabItem>[
      const _TabItem(id: 'dashboard', label: 'Home', icon: Icons.home_rounded),
      const _TabItem(id: 'tasks', label: 'Tasks', icon: Icons.check_box_outlined),
      const _TabItem(id: 'map', label: 'Map', icon: Icons.map_rounded),
      const _TabItem(id: 'notifications', label: 'Alerts', icon: Icons.notifications_rounded),
      const _TabItem(id: 'profile', label: 'Profile', icon: Icons.person_rounded),
    ];

    final Color surface = Theme.of(context).colorScheme.surface;
    final Color divider = Theme.of(context).dividerColor;
    final Color inactive = Theme.of(context).textTheme.bodySmall?.color?.withValues(alpha: 0.6) ?? _textSecondary;
    return SafeArea(
      top: false,
      child: Container(
        decoration: BoxDecoration(color: surface, border: Border(top: BorderSide(color: divider))),
        height: 72,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: tabs.map((
            _TabItem tab,
          ) {
            final bool isActive = activeTab == tab.id;
            final Color color = isActive ? _ngoGreen : inactive;
            return Expanded(
              child: InkWell(
                onTap: () => onTabChange(tab.id),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Icon(tab.icon, color: color, size: 24),
                    const SizedBox(height: 4),
                    Text(
                      tab.label,
                      style: TextStyle(color: color, fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _TabItem {
  const _TabItem({required this.id, required this.label, required this.icon});
  final String id;
  final String label;
  final IconData icon;
}


