import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';
import '../config/app_colors.dart';
import '../services/session_manager.dart';

class NotificationBell extends StatefulWidget {
  const NotificationBell({super.key});

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell>
    with SingleTickerProviderStateMixin {
  late AnimationController _shake;
  int _unread = 0;
  final List<_NotifItem> _notifications = [];
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _shake = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _loadNotifications();
    // Refresh notifications every 30 seconds for interactivity
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _loadNotifications());
  }

  @override
  void dispose() {
    _shake.dispose();
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadNotifications() async {
    final user = await SessionManager.getUser();
    if (user == null) return;
    try {
      final url = Uri.parse(ApiConfig.getNotifications).replace(queryParameters: {
        'user_id': user.id.toString(),
        'role': user.role,
      });
      final res = await http.get(url).timeout(const Duration(seconds: 10));
      final decoded = jsonDecode(res.body);
      if (decoded['success'] == true) {
        final List<dynamic> data = decoded['data'] ?? [];
        final prefs = await SharedPreferences.getInstance();
        final readIds = prefs.getStringList('read_notifications') ?? [];

        final List<_NotifItem> list = [];
        int unreadCount = 0;

        for (final item in data) {
          final id = item['id'].toString();
          final isRead = readIds.contains(id);
          if (!isRead) {
            unreadCount++;
          }

          // Map icon string to IconData
          IconData iconData = Icons.info_outline;
          switch (item['icon']) {
            case 'volunteer_activism': iconData = Icons.volunteer_activism_outlined; break;
            case 'check_circle':       iconData = Icons.check_circle_outline; break;
            case 'cancel':             iconData = Icons.cancel_outlined; break;
            case 'inbox':              iconData = Icons.inbox_outlined; break;
            case 'star':               iconData = Icons.star_outline; break;
            case 'person_add':         iconData = Icons.person_add_alt_1_outlined; break;
            case 'star_half':          iconData = Icons.star_half_outlined; break;
          }

          // Map color string to Color
          Color color = AppColors.primary;
          if (item['color'] != null) {
            final colorVal = int.tryParse(item['color']);
            if (colorVal != null) {
              color = Color(colorVal);
            }
          }

          // Formatted time description (e.g. from MySQL timestamp "2026-06-07 12:34:56")
          String timeText = item['time'] ?? '';
          try {
            final dt = DateTime.parse(item['time']);
            final diff = DateTime.now().difference(dt);
            if (diff.inMinutes < 1) {
              timeText = 'Baru saja';
            } else if (diff.inMinutes < 60) {
              timeText = '${diff.inMinutes} menit lalu';
            } else if (diff.inHours < 24) {
              timeText = '${diff.inHours} jam lalu';
            } else {
              timeText = '${diff.inDays} hari lalu';
            }
          } catch (_) {}

          list.add(_NotifItem(
            id: id,
            icon: iconData,
            color: color,
            title: item['title'] ?? '',
            subtitle: item['subtitle'] ?? '',
            time: timeText,
            isRead: isRead,
          ));
        }

        if (mounted) {
          setState(() {
            _notifications.clear();
            _notifications.addAll(list);
            _unread = unreadCount;
          });
          
          if (_unread > 0 && !_shake.isAnimating) {
            _shake.repeat(reverse: true, period: const Duration(milliseconds: 600));
            Future.delayed(const Duration(seconds: 3), () {
              if (mounted) _shake.stop();
            });
          }
        }
      }
    } catch (_) {}
  }

  Future<void> _markAllAsRead() async {
    final prefs = await SharedPreferences.getInstance();
    final readIds = prefs.getStringList('read_notifications') ?? [];
    
    for (final notif in _notifications) {
      if (!readIds.contains(notif.id)) {
        readIds.add(notif.id);
      }
      notif.isRead = true;
    }
    
    await prefs.setStringList('read_notifications', readIds);
    setState(() {
      _unread = 0;
    });
  }

  void _showPanel(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => const _NotificationPanel(),
    ).then((_) {
      _loadNotifications();
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _shake,
      builder: (_, child) => Transform.rotate(
        angle: _shake.value * 0.1,
        child: child,
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => _showPanel(context),
            tooltip: 'Notifikasi',
          ),
          if (_unread > 0)
            Positioned(
              right: 8,
              top: 8,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: AppColors.danger,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                child: Text(
                  '$_unread',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Poppins',
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _NotifItem {
  final String id;
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String time;
  bool isRead;

  _NotifItem({
    required this.id,
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.time,
    this.isRead = false,
  });
}

class _NotificationPanel extends StatefulWidget {
  const _NotificationPanel();

  @override
  State<_NotificationPanel> createState() => _NotificationPanelState();
}

class _NotificationPanelState extends State<_NotificationPanel> {
  bool _loading = true;
  List<_NotifItem> _notifications = [];
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final user = await SessionManager.getUser();
      if (user == null) {
        setState(() {
          _loading = false;
          _error = 'Sesi pengguna tidak ditemukan';
        });
        return;
      }
      final url = Uri.parse(ApiConfig.getNotifications).replace(queryParameters: {
        'user_id': user.id.toString(),
        'role': user.role,
      });
      final res = await http.get(url).timeout(const Duration(seconds: 15));
      final decoded = jsonDecode(res.body);
      if (decoded['success'] == true) {
        final List<dynamic> data = decoded['data'] ?? [];
        final prefs = await SharedPreferences.getInstance();
        final readIds = prefs.getStringList('read_notifications') ?? [];

        final List<_NotifItem> list = [];
        for (final item in data) {
          final id = item['id'].toString();
          final isRead = readIds.contains(id);

          IconData iconData = Icons.info_outline;
          switch (item['icon']) {
            case 'volunteer_activism': iconData = Icons.volunteer_activism_outlined; break;
            case 'check_circle':       iconData = Icons.check_circle_outline; break;
            case 'cancel':             iconData = Icons.cancel_outlined; break;
            case 'inbox':              iconData = Icons.inbox_outlined; break;
            case 'star':               iconData = Icons.star_outline; break;
            case 'person_add':         iconData = Icons.person_add_alt_1_outlined; break;
            case 'star_half':          iconData = Icons.star_half_outlined; break;
          }

          Color color = AppColors.primary;
          if (item['color'] != null) {
            String colorStr = item['color'].toString().replaceAll('#', '').replaceAll('0x', '');
            if (colorStr.length == 6) {
              colorStr = 'FF' + colorStr;
            }
            final colorVal = int.tryParse(colorStr, radix: 16);
            if (colorVal != null) {
              color = Color(colorVal);
            }
          }

          String timeText = item['time'] ?? '';
          try {
            final dt = DateTime.parse(item['time']);
            final diff = DateTime.now().difference(dt);
            if (diff.inMinutes < 1) {
              timeText = 'Baru saja';
            } else if (diff.inMinutes < 60) {
              timeText = '${diff.inMinutes} menit lalu';
            } else if (diff.inHours < 24) {
              timeText = '${diff.inHours} jam lalu';
            } else {
              timeText = '${diff.inDays} hari lalu';
            }
          } catch (_) {}

          list.add(_NotifItem(
            id: id,
            icon: iconData,
            color: color,
            title: item['title'] ?? '',
            subtitle: item['subtitle'] ?? '',
            time: timeText,
            isRead: isRead,
          ));
        }

        // Mark all as read
        for (final notif in list) {
          if (!readIds.contains(notif.id)) {
            readIds.add(notif.id);
          }
          notif.isRead = true;
        }
        await prefs.setStringList('read_notifications', readIds);

        if (mounted) {
          setState(() {
            _notifications = list;
            _loading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _loading = false;
            _error = decoded['message'] ?? 'Gagal memuat notifikasi';
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Terjadi kesalahan koneksi';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.72,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryPale,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.notifications_active_outlined,
                      color: AppColors.primary, size: 22),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Notifikasi',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Tutup',
                      style: TextStyle(
                          fontFamily: 'Poppins',
                          color: AppColors.subtitle,
                          fontSize: 13)),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : _error.isNotEmpty
                    ? Center(
                        child: Text(_error, style: const TextStyle(fontFamily: 'Poppins', color: AppColors.subtitle)),
                      )
                    : _notifications.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: const BoxDecoration(color: AppColors.primaryPale, shape: BoxShape.circle),
                                  child: const Icon(Icons.notifications_none_outlined, size: 36, color: AppColors.primary),
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'Belum ada notifikasi',
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'Aktivitas terbaru Anda akan muncul di sini',
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    color: AppColors.subtitle,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            itemCount: _notifications.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1, indent: 72, color: AppColors.border),
                            itemBuilder: (_, i) {
                              final n = _notifications[i];
                              return Container(
                                color: Colors.transparent,
                                child: ListTile(
                                  contentPadding:
                                      const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                                  leading: Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: n.color.withOpacity(0.12),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(n.icon, color: n.color, size: 22),
                                  ),
                                  title: Text(
                                    n.title,
                                    style: const TextStyle(
                                      fontFamily: 'Poppins',
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const SizedBox(height: 2),
                                      Text(
                                        n.subtitle,
                                        style: const TextStyle(
                                          fontFamily: 'Poppins',
                                          fontSize: 11,
                                          color: AppColors.subtitle,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        n.time,
                                        style: const TextStyle(
                                          fontFamily: 'Poppins',
                                          fontSize: 10,
                                          color: AppColors.subtitle,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}
