import 'dart:async';

import 'package:flutter/material.dart';

/// Shows [snackBar] as a notification at the top of the screen.
///
/// The bottom of every page already holds the floating navigation bar and
/// buttons such as "Add Recipe", so a normal SnackBar would cover them. This
/// takes the same [SnackBar] (content, background colour, action, duration)
/// and shows it below the status bar instead. Showing a new one replaces the
/// current one, like `hideCurrentSnackBar()..showSnackBar()`.
void showTopSnackBar(BuildContext context, SnackBar snackBar) {
  hideTopSnackBar();
  final overlay = Overlay.of(context, rootOverlay: true);
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _TopSnackBar(
      snackBar: snackBar,
      onClosed: () {
        if (_current == entry) _current = null;
        if (entry.mounted) entry.remove();
      },
    ),
  );
  _current = entry;
  overlay.insert(entry);
}

/// Removes the notification shown by [showTopSnackBar], if any.
void hideTopSnackBar() {
  final entry = _current;
  _current = null;
  if (entry != null && entry.mounted) entry.remove();
}

OverlayEntry? _current;

const _slideTime = Duration(milliseconds: 250);

class _TopSnackBar extends StatefulWidget {
  const _TopSnackBar({required this.snackBar, required this.onClosed});

  final SnackBar snackBar;
  final VoidCallback onClosed;

  @override
  State<_TopSnackBar> createState() => _TopSnackBarState();
}

class _TopSnackBarState extends State<_TopSnackBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _visible;
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _slideTime,
      reverseDuration: _slideTime,
    );
    _visible = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _controller.forward();
    // Same as ScaffoldMessenger: a timer for how long it stays, cancelled in
    // dispose so nothing is left running when the screen goes away.
    _hideTimer = Timer(widget.snackBar.duration, _close);
  }

  Future<void> _close() async {
    _hideTimer?.cancel();
    if (!mounted) return;
    await _controller.reverse();
    if (mounted) widget.onClosed();
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final snackTheme = theme.snackBarTheme;
    final bar = widget.snackBar;
    final background =
        bar.backgroundColor ??
        snackTheme.backgroundColor ??
        theme.colorScheme.inverseSurface;
    final textStyle =
        snackTheme.contentTextStyle ??
        theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onInverseSurface,
        );
    final action = bar.action;

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: AnimatedBuilder(
            animation: _visible,
            builder: (context, child) => Opacity(
              opacity: _visible.value,
              child: FractionalTranslation(
                translation: Offset(0, (_visible.value - 1) * 0.6),
                child: child,
              ),
            ),
            child: Dismissible(
              key: UniqueKey(),
              direction: DismissDirection.up,
              onDismissed: (_) => widget.onClosed(),
              child: Semantics(
                liveRegion: true,
                container: true,
                child: Material(
                  color: background,
                  elevation: 6,
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      action == null ? 14 : 4,
                      action == null ? 16 : 4,
                      action == null ? 14 : 4,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: DefaultTextStyle.merge(
                            style: textStyle,
                            child: bar.content,
                          ),
                        ),
                        if (action != null)
                          TextButton(
                            onPressed: () {
                              action.onPressed();
                              _close();
                            },
                            style: TextButton.styleFrom(
                              foregroundColor:
                                  action.textColor ??
                                  snackTheme.actionTextColor ??
                                  theme.colorScheme.inversePrimary,
                            ),
                            child: Text(action.label),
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
