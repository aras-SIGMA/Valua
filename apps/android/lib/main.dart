import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/valua_home.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ValuaApp());
}

class ValuaThemeScope extends InheritedWidget {
  final ThemeMode themeMode;
  final ValueChanged<Offset?> onToggleTheme;

  const ValuaThemeScope({
    super.key,
    required this.themeMode,
    required this.onToggleTheme,
    required super.child,
  });

  static ValuaThemeScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ValuaThemeScope>();

  @override
  bool updateShouldNotify(ValuaThemeScope oldWidget) => themeMode != oldWidget.themeMode;
}

class ValuaApp extends StatefulWidget {
  final ThemeMode? themeMode;
  const ValuaApp({super.key, this.themeMode});

  @override
  State<ValuaApp> createState() => _ValuaAppState();
}

class _ValuaAppState extends State<ValuaApp> with SingleTickerProviderStateMixin {
  static const _themeKey = 'valua_theme_mode_v1';
  final GlobalKey _boundaryKey = GlobalKey();
  late ThemeMode _mode;
  late final AnimationController _revealController;
  ui.Image? _previousSnapshot;
  Offset? _revealOrigin;
  bool _isAnimating = false;

  @override
  void initState() {
    super.initState();
    _mode = widget.themeMode ?? ThemeMode.light;
    _revealController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _clearSnapshot();
        }
      });
    if (widget.themeMode == null) _loadTheme();
  }

  @override
  void dispose() {
    _clearSnapshot(rebuild: false);
    _revealController.dispose();
    super.dispose();
  }

  void _clearSnapshot({bool rebuild = true}) {
    final old = _previousSnapshot;
    _previousSnapshot = null;
    _revealOrigin = null;
    if (old != null) old.dispose();
    if (rebuild && mounted) setState(() {});
  }

  Future<void> _loadTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_themeKey);
      if (!mounted) return;
      if (raw == 'dark') setState(() => _mode = ThemeMode.dark);
      if (raw == 'light') setState(() => _mode = ThemeMode.light);
    } catch (_) {}
  }

  Future<void> _saveTheme(ThemeMode mode) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_themeKey, mode == ThemeMode.dark ? 'dark' : 'light');
    } catch (_) {}
  }

  Future<void> _toggleTheme(Offset? origin) async {
    final next = _mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    final disableAnimations = WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations;

    if (origin != null && !disableAnimations && !_isAnimating) {
      _isAnimating = true;
      try {
        final boundary = _boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
        if (boundary != null && boundary.hasSize) {
          final snapshot = await boundary.toImage(
            pixelRatio: View.of(context).devicePixelRatio.clamp(1.0, 2.0),
          );
          if (!mounted) {
            snapshot.dispose();
            _isAnimating = false;
            return;
          }
          _previousSnapshot?.dispose();
          _revealController.reset();
          setState(() {
            _previousSnapshot = snapshot;
            _revealOrigin = origin;
            _mode = next;
          });
          _saveTheme(next);
          _revealController.forward();
          return;
        }
      } catch (_) {
        // Fallback ke perpindahan langsung jika snapshot gagal
      } finally {
        _isAnimating = false;
      }
    }

    setState(() => _mode = next);
    await _saveTheme(next);
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = _previousSnapshot;
    final origin = _revealOrigin;
    return ValuaThemeScope(
      themeMode: _mode,
      onToggleTheme: _toggleTheme,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              key: _boundaryKey,
              child: MaterialApp(
                title: 'Valua',
                debugShowCheckedModeBanner: false,
                theme: ValuaTheme.light,
                darkTheme: ValuaTheme.dark,
                themeMode: _mode,
                home: const ValuaHome(),
              ),
            ),
            if (snapshot != null && origin != null)
              IgnorePointer(
                child: AnimatedBuilder(
                  animation: _revealController,
                  builder: (context, _) => CustomPaint(
                    painter: _CircularRevealPainter(
                      snapshot: snapshot,
                      origin: origin,
                      progress: Curves.easeInOut.transform(_revealController.value),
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

class _CircularRevealPainter extends CustomPainter {
  final ui.Image snapshot;
  final Offset origin;
  final double progress;

  _CircularRevealPainter({
    required this.snapshot,
    required this.origin,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final maxDx = math.max(origin.dx, size.width - origin.dx);
    final maxDy = math.max(origin.dy, size.height - origin.dy);
    final maxRadius = math.sqrt(maxDx * maxDx + maxDy * maxDy);
    final currentRadius = maxRadius * progress;

    final outer = Path()..addRect(Offset.zero & size);
    final inner = Path()..addOval(Rect.fromCircle(center: origin, radius: currentRadius));
    final ring = Path.combine(PathOperation.difference, outer, inner);

    canvas.save();
    canvas.clipPath(ring);
    final src = Rect.fromLTWH(0, 0, snapshot.width.toDouble(), snapshot.height.toDouble());
    final dst = Offset.zero & size;
    canvas.drawImageRect(snapshot, src, dst, Paint());
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CircularRevealPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.snapshot != snapshot || oldDelegate.origin != origin;
}
