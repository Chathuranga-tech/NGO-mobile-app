import 'package:flutter/material.dart';

// Top-level tokens used by helper widgets in this file
const Color _ngoGreen = Color(0xFF16A34A);
const Color _ngoBlue = Color(0xFF2563EB);
const Color _ngoOrange = Color(0xFFF59E0B);
const Color _textPrimary = Color(0xFF111827);
const Color _textSecondary = Color(0xFF6B7280);
const Color _neutralBg = Color(0xFFF3F4F6);
const Color _border = Color(0xFFE5E7EB);

class CommunicationScreen extends StatefulWidget {
  const CommunicationScreen({super.key});

  @override
  State<CommunicationScreen> createState() => _CommunicationScreenState();
}

class _CommunicationScreenState extends State<CommunicationScreen> with SingleTickerProviderStateMixin {
  static const Color _ngoGreen = Color(0xFF16A34A);
  static const Color _ngoBlue = Color(0xFF2563EB);
  static const Color _ngoOrange = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFF111827);
  static const Color _textSecondary = Color(0xFF6B7280);
  static const Color _neutralBg = Color(0xFFF3F4F6);
  static const Color _border = Color(0xFFE5E7EB);

  int? _activeChatId;
  final TextEditingController _messageController = TextEditingController();

  final List<Map<String, dynamic>> _chats = <Map<String, dynamic>>[
    <String, dynamic>{'id': 1, 'name': 'Field Team Alpha', 'lastMessage': 'Meeting at 2 PM confirmed', 'time': '10:30 AM', 'unread': 3, 'avatar': 'FT', 'isGroup': true},
    <String, dynamic>{'id': 2, 'name': 'Dr. Michael Chen', 'lastMessage': 'Please review the health survey data', 'time': '9:15 AM', 'unread': 0, 'avatar': 'MC', 'isGroup': false},
    <String, dynamic>{'id': 3, 'name': 'Resource Distribution', 'lastMessage': 'Emma: Need 50 more food packages', 'time': 'Yesterday', 'unread': 1, 'avatar': 'RD', 'isGroup': true},
  ];

  final List<Map<String, dynamic>> _announcements = <Map<String, dynamic>>[
    <String, dynamic>{'id': 1, 'title': 'New Safety Protocol Update', 'content': 'All field workers must complete safety training by Oct 10. Click here to access the training module.', 'author': 'HR Department', 'date': 'Oct 3, 2025', 'pinned': true},
    <String, dynamic>{'id': 2, 'title': 'Monthly Impact Report Published', 'content': 'Great work team! We reached 5,000 beneficiaries last month. View the full report in the dashboard.', 'author': 'Management', 'date': 'Oct 1, 2025', 'pinned': true},
    <String, dynamic>{'id': 3, 'title': 'Holiday Schedule Announcement', 'content': 'Office will be closed on Oct 15-16 for regional holidays. Emergency hotline remains active.', 'author': 'HR Department', 'date': 'Sep 28, 2025', 'pinned': false},
  ];

  final List<Map<String, dynamic>> _chatMessages = <Map<String, dynamic>>[
    <String, dynamic>{'id': 1, 'sender': 'Emma Williams', 'message': 'Hey team, we need to coordinate for tomorrow', 'time': '9:00 AM', 'isSelf': false},
    <String, dynamic>{'id': 2, 'sender': 'You', 'message': 'Sure, what time works for everyone?', 'time': '9:05 AM', 'isSelf': true},
    <String, dynamic>{'id': 3, 'sender': 'James Rodriguez', 'message': 'I can do 2 PM', 'time': '9:10 AM', 'isSelf': false},
    <String, dynamic>{'id': 4, 'sender': 'You', 'message': 'Perfect, meeting at 2 PM confirmed', 'time': '10:30 AM', 'isSelf': true},
  ];

  void _handleSendMessage() {
    final String text = _messageController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _chatMessages.add(<String, dynamic>{
        'id': DateTime.now().millisecondsSinceEpoch,
        'sender': 'You',
        'message': text,
        'time': _formatTime(TimeOfDay.now()),
        'isSelf': true,
      });
      _messageController.clear();
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_activeChatId != null) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Column(
            children: <Widget>[
              // Chat Header
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: <Color>[_ngoGreen, _ngoBlue]),
                ),
                child: Row(
                  children: <Widget>[
                    IconButton(
                      onPressed: () => setState(() => _activeChatId = null),
                      icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
                    ),
                    _Avatar(initials: 'FT', border: true),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('Field Team Alpha', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                          SizedBox(height: 2),
                          Opacity(opacity: 0.8, child: Text('5 members • 3 online', style: TextStyle(color: Colors.white, fontSize: 12))),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Messages
              Expanded(
                child: Container(
                  color: _neutralBg,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    itemCount: _chatMessages.length,
                    itemBuilder: (BuildContext context, int idx) {
                      final Map<String, dynamic> msg = _chatMessages[idx];
                      final bool isSelf = msg['isSelf'] as bool;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          mainAxisAlignment: isSelf ? MainAxisAlignment.end : MainAxisAlignment.start,
                          children: <Widget>[
                            ConstrainedBox(
                              constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                              child: Column(
                                crossAxisAlignment: isSelf ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                                children: <Widget>[
                                  if (!isSelf)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 4, left: 4),
                                      child: Text('${msg['sender']}', style: const TextStyle(fontSize: 11, color: _textSecondary)),
                                    ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                    decoration: BoxDecoration(
                                      color: isSelf ? _ngoGreen : Colors.white,
                                      borderRadius: BorderRadius.only(
                                        topLeft: const Radius.circular(18),
                                        topRight: const Radius.circular(18),
                                        bottomLeft: Radius.circular(isSelf ? 18 : 6),
                                        bottomRight: Radius.circular(isSelf ? 6 : 18),
                                      ),
                                      boxShadow: <BoxShadow>[
                                        if (!isSelf)
                                          const BoxShadow(color: Color(0x12000000), blurRadius: 12, offset: Offset(0, 6)),
                                      ],
                                    ),
                                    child: Column(
                                      crossAxisAlignment: isSelf ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          '${msg['message']}',
                                          style: TextStyle(color: isSelf ? Colors.white : _textPrimary, fontSize: 14),
                                        ),
                                        const SizedBox(height: 6),
                                        Text('${msg['time']}', style: TextStyle(fontSize: 11, color: isSelf ? Colors.white70 : Colors.grey[600])),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),

              // Input
              Container(
                decoration: BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: _border))),
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: <Widget>[
                    _IconPill(icon: Icons.image_outlined),
                    const SizedBox(width: 8),
                    _IconPill(icon: Icons.place_outlined),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(color: _neutralBg, borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: TextField(
                          controller: _messageController,
                          onSubmitted: (_) => _handleSendMessage(),
                          decoration: const InputDecoration(border: InputBorder.none, hintText: 'Type a message...'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 44,
                      height: 44,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          padding: EdgeInsets.zero,
                          backgroundColor: _ngoGreen,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: _handleSendMessage,
                        child: const Icon(Icons.send, color: Colors.white, size: 20),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Tabs layout
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: <Color>[_ngoGreen, _ngoBlue]),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Communication', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                  SizedBox(height: 4),
                  Opacity(opacity: 0.8, child: Text('Team chats and announcements', style: TextStyle(color: Colors.white, fontSize: 12))),
                ],
              ),
            ),

            // Tabs
            DefaultTabController(
              length: 2,
              child: Expanded(
                child: Column(
                  children: <Widget>[
                    Container(
                      color: Colors.white,
                      child: TabBar(
                        labelColor: _ngoGreen,
                        unselectedLabelColor: _textPrimary,
                        indicatorColor: _ngoGreen,
                        tabs: const <Widget>[
                          Tab(icon: Icon(Icons.chat_bubble_outline, size: 18), text: 'Chats'),
                          Tab(icon: Icon(Icons.campaign_outlined, size: 18), text: 'Announcements'),
                        ],
                      ),
                    ),
                    Expanded(
                      child: TabBarView(
                        children: <Widget>[
                          // Chats
                          Container(
                            color: Colors.white,
                            child: ListView.separated(
                              separatorBuilder: (_, __) => Divider(height: 1, color: _border),
                              itemCount: _chats.length,
                              itemBuilder: (BuildContext context, int index) {
                                final Map<String, dynamic> chat = _chats[index];
                                return InkWell(
                                  onTap: () => setState(() => _activeChatId = chat['id'] as int),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Stack(
                                          clipBehavior: Clip.none,
                                          children: <Widget>[
                                            _Avatar(
                                              initials: chat['avatar'] as String,
                                              bg: (chat['isGroup'] as bool) ? _ngoBlue.withValues(alpha: 0.1) : _ngoGreen.withValues(alpha: 0.1),
                                              fg: (chat['isGroup'] as bool) ? _ngoBlue : _ngoGreen,
                                            ),
                                            if (chat['isGroup'] as bool)
                                              Positioned(
                                                right: -2,
                                                bottom: -2,
                                                child: Container(
                                                  width: 20,
                                                  height: 20,
                                                  decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: const <BoxShadow>[BoxShadow(color: Color(0x14000000), blurRadius: 6)]),
                                                  alignment: Alignment.center,
                                                  child: Icon(Icons.group, size: 12, color: _ngoBlue),
                                                ),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: <Widget>[
                                              Row(
                                                children: <Widget>[
                                                  Expanded(
                                                    child: Text('${chat['name']}', style: const TextStyle(color: _textPrimary, fontSize: 14, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Text('${chat['time']}', style: const TextStyle(color: _textSecondary, fontSize: 12)),
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              Row(
                                                children: <Widget>[
                                                  Expanded(
                                                    child: Text('${chat['lastMessage']}', style: const TextStyle(color: _textSecondary, fontSize: 13), overflow: TextOverflow.ellipsis),
                                                  ),
                                                  if ((chat['unread'] as int) > 0)
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                      decoration: BoxDecoration(color: _ngoGreen, borderRadius: BorderRadius.circular(10)),
                                                      child: Text('${chat['unread']}', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                                                    ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          // Announcements
                          SingleChildScrollView(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                children: _announcements.map((Map<String, dynamic> a) {
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: _Card(
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: <Widget>[
                                          if (a['pinned'] as bool)
                                            Padding(
                                              padding: const EdgeInsets.only(right: 8, top: 2),
                                              child: Icon(Icons.push_pin, size: 18, color: _ngoOrange),
                                            ),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: <Widget>[
                                                Text('${a['title']}', style: const TextStyle(color: _textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
                                                const SizedBox(height: 6),
                                                Text('${a['content']}', style: const TextStyle(color: _textSecondary, fontSize: 13)),
                                                const SizedBox(height: 8),
                                                Row(
                                                  children: <Widget>[
                                                    Text('${a['author']}', style: const TextStyle(color: _textSecondary, fontSize: 12)),
                                                    const SizedBox(width: 6),
                                                    const Text('•', style: TextStyle(color: _textSecondary, fontSize: 12)),
                                                    const SizedBox(width: 6),
                                                    Text('${a['date']}', style: const TextStyle(color: _textSecondary, fontSize: 12)),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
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

  static String _formatTime(TimeOfDay t) {
    final int h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final String m = t.minute.toString().padLeft(2, '0');
    final String period = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '$h:$m $period';
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.initials, this.bg, this.fg, this.border = false});
  final String initials;
  final Color? bg;
  final Color? fg;
  final bool border;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bg ?? Colors.white,
        border: border ? Border.all(color: Colors.white, width: 2) : null,
      ),
      alignment: Alignment.center,
      child: Text(initials, style: TextStyle(color: fg ?? _ngoGreen, fontWeight: FontWeight.w700)),
    );
  }
}

class _IconPill extends StatelessWidget {
  const _IconPill({required this.icon});
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(color: _neutralBg, borderRadius: BorderRadius.circular(12)),
      alignment: Alignment.center,
      child: Icon(icon, color: _textSecondary, size: 20),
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


