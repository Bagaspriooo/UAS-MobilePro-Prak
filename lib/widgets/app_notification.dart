import 'dart:async';

import 'package:flutter/material.dart';

OverlayEntry? _activeEntry;
Timer? _activeTimer;

void _dismissActive() {
  _activeTimer?.cancel();
  _activeTimer = null;
  final entry = _activeEntry;
  _activeEntry = null;
  if (entry != null && entry.mounted) entry.remove();
}

/// Notifikasi pop up di bagian atas layar. Hilang sendiri setelah 3 detik,
/// atau saat disentuh. Hanya satu notifikasi tampil dalam satu waktu.
void showAppNotification(
  BuildContext context, {
  required String title,
  String? message,
  IconData icon = Icons.notifications_active_outlined,
  Color? color,
}) {
  if (!context.mounted) return;
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;

  _dismissActive();
  final accent = color ?? Theme.of(context).colorScheme.primary;

  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _NotificationCard(
      title: title,
      message: message,
      icon: icon,
      color: accent,
      onClose: () {
        if (_activeEntry == entry) _dismissActive();
      },
    ),
  );
  _activeEntry = entry;
  overlay.insert(entry);
  _activeTimer = Timer(const Duration(seconds: 3), () {
    if (_activeEntry == entry) _dismissActive();
  });
}

/// Dialog sambutan setelah login / daftar.
Future<void> showWelcomeDialog(BuildContext context, String name) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: const Icon(Icons.celebration_outlined, size: 40),
      title: Text('Selamat datang, $name!'),
      content: const Text(
        'Senang kamu bergabung di Nusantara Rasa. Temukan resep favoritmu, '
        'simpan, dan bagikan ulasanmu.',
        textAlign: TextAlign.center,
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Mulai memasak'),
        ),
      ],
    ),
  );
}

class _NotificationCard extends StatefulWidget {
  const _NotificationCard({
    required this.title,
    required this.message,
    required this.icon,
    required this.color,
    required this.onClose,
  });

  final String title;
  final String? message;
  final IconData icon;
  final Color color;
  final VoidCallback onClose;

  @override
  State<_NotificationCard> createState() => _NotificationCardState();
}

class _NotificationCardState extends State<_NotificationCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final top = MediaQuery.paddingOf(context).top;

    return Positioned(
      top: top + 12,
      left: 16,
      right: 16,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, -1.4),
          end: Offset.zero,
        ).animate(
          CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
        ),
        child: FadeTransition(
          opacity: _controller,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Material(
                color: scheme.inverseSurface,
                elevation: 8,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: widget.onClose,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor:
                              widget.color.withValues(alpha: 0.22),
                          child: Icon(widget.icon, color: widget.color),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                widget.title,
                                style: TextStyle(
                                  color: scheme.onInverseSurface,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (widget.message != null)
                                Text(
                                  widget.message!,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: scheme.onInverseSurface
                                        .withValues(alpha: 0.8),
                                    fontSize: 13,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.close,
                          size: 18,
                          color:
                              scheme.onInverseSurface.withValues(alpha: 0.7),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
