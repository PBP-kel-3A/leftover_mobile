import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:leftover_mobile/screens/main_screen.dart';

/// Warna splash, diambil dari desain "It's LeftOver".
class SplashColors {
  static const background = Color(0xFF284637);
  static const tile = Color(0xFF3E5239);
  static const tileBright = Color(0xFF4D6340);
  static const gridLine = Color(0x8C4A5D49);
  static const cream = Color(0xFFF3E0A2);
  static const gold = Color(0xFFE9C46A);
  static const maroon = Color(0xFF7C190F);
}

/// Layar pembuka: kotak hijau berkelap-kelip, logo muncul, lalu tulisan
/// LEFTOVER jatuh dari atas. Setelah [duration] pindah ke [nextBuilder].
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    this.nextBuilder,
    this.duration = const Duration(milliseconds: 2800),
    this.waitForLogos = true,
  });

  /// Halaman sesudah splash (default: MainScreen).
  final WidgetBuilder? nextBuilder;
  final Duration duration;

  /// false di tes widget: gambar tidak benar-benar dimuat di sana.
  final bool waitForLogos;

  static const emblemAsset = 'assets/images/logo_emblem.png';
  static const wordmarkAsset = 'assets/images/logo_wordmark.png';

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  // Urutan intro: logo pop -> LEFTOVER jatuh -> titik loading muncul
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  );
  late final AnimationController _dots = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );

  late final Animation<double> _emblemScale = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.1, 0.5, curve: Curves.easeOutBack),
  );
  late final Animation<double> _wordmarkDrop = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.42, 0.85, curve: Curves.easeOutBack),
  );
  late final Animation<double> _dotsFade = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.85, 1, curve: Curves.easeOut),
  );

  Timer? _navigateTimer;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _dots.repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _loadLogosThenStart();
  }

  /// Tunggu logo selesai dimuat (maks. 3 detik, mis. saat web pertama kali
  /// dibuka dengan jaringan lambat) supaya animasi tidak jalan tanpa gambar.
  Future<void> _loadLogosThenStart() async {
    final loading = Future.wait([
      precacheImage(const AssetImage(SplashScreen.emblemAsset), context),
      precacheImage(const AssetImage(SplashScreen.wordmarkAsset), context),
    ]);
    if (widget.waitForLogos) {
      await loading.timeout(const Duration(seconds: 3), onTimeout: () => []);
    }
    if (!mounted) return;

    _intro.forward().whenComplete(() {
      if (mounted) _float.repeat(reverse: true);
    });
    _navigateTimer = Timer(widget.duration, _goNext);
  }

  void _goNext() {
    if (!mounted) return;
    final builder = widget.nextBuilder ?? (_) => const MainScreen();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (context, _, _) => builder(context),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _navigateTimer?.cancel();
    _intro.dispose();
    _float.dispose();
    _dots.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SplashColors.background,
      body: LayoutBuilder(
        builder: (context, constraints) {
          // Ukuran logo mengikuti lebar layar, dibatasi untuk tablet/web
          final width = min(constraints.maxWidth, 480.0);
          final emblemSize = width * 0.42;
          final wordmarkWidth = width * 0.84;

          return Stack(
            fit: StackFit.expand,
            children: [
              const TwinklingTiles(),
              const _Vignette(),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildEmblem(emblemSize),
                    SizedBox(height: width * 0.09),
                    _buildWordmark(wordmarkWidth),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: constraints.maxHeight * 0.11,
                child: FadeTransition(
                  opacity: _dotsFade,
                  child: _LoadingDots(animation: _dots),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEmblem(double size) {
    return AnimatedBuilder(
      animation: Listenable.merge([_emblemScale, _float]),
      builder: (context, child) {
        final t = _emblemScale.value;
        final floatY = -6 * Curves.easeInOut.transform(_float.value);
        return Transform.translate(
          offset: Offset(0, floatY),
          child: Transform.rotate(
            angle: (1 - t) * -0.44, // ~ -25 derajat -> 0
            child: Transform.scale(scale: t, child: child),
          ),
        );
      },
      child: Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Color(0x59000000),
              blurRadius: 18,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Image.asset(
          SplashScreen.emblemAsset,
          semanticLabel: 'LeftOver logo',
        ),
      ),
    );
  }

  Widget _buildWordmark(double width) {
    return AnimatedBuilder(
      animation: _wordmarkDrop,
      builder: (context, child) {
        final t = _wordmarkDrop.value;
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, (1 - t) * -80),
            child: Transform.scale(scale: 1 + (1 - t) * 0.1, child: child),
          ),
        );
      },
      child: Image.asset(
        SplashScreen.wordmarkAsset,
        width: width,
        semanticLabel: 'LeftOver',
      ),
    );
  }
}

/// Grid kotak hijau; beberapa kotak acak menyala lalu meredup terus-menerus.
class TwinklingTiles extends StatefulWidget {
  const TwinklingTiles({super.key, this.cellSize = 36, this.seed});

  final double cellSize;

  /// Untuk tes: pola kelap-kelip yang sama setiap kali.
  final int? seed;

  @override
  State<TwinklingTiles> createState() => _TwinklingTilesState();
}

class _TwinklingTilesState extends State<TwinklingTiles>
    with SingleTickerProviderStateMixin {
  late final Random _random = Random(widget.seed);
  late final AnimationController _ticker = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..repeat();

  final Stopwatch _clock = Stopwatch()..start();
  final List<_Twinkle> _twinkles = [];
  Timer? _spawnTimer;
  int _cols = 0;
  int _rows = 0;

  @override
  void initState() {
    super.initState();
    _spawnTimer = Timer.periodic(
      const Duration(milliseconds: 260),
      (_) => _spawn(),
    );
  }

  void _spawn() {
    if (_cols == 0 || _rows == 0) return;
    final now = _clock.elapsedMilliseconds;
    _twinkles.removeWhere((t) => now > t.start + t.duration);

    final count = 3 + _random.nextInt(4);
    for (var i = 0; i < count; i++) {
      final col = _random.nextInt(_cols);
      final row = _random.nextInt(_rows);
      if (_twinkles.any((t) => t.col == col && t.row == row)) continue;
      _twinkles.add(
        _Twinkle(
          col: col,
          row: row,
          start: now,
          duration: 1200 + _random.nextInt(1400),
          bright: _random.nextDouble() < 0.3,
        ),
      );
    }
  }

  @override
  void dispose() {
    _spawnTimer?.cancel();
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _cols = (constraints.maxWidth / widget.cellSize).ceil() + 1;
        _rows = (constraints.maxHeight / widget.cellSize).ceil() + 1;
        return RepaintBoundary(
          child: CustomPaint(
            painter: _TilesPainter(
              repaint: _ticker,
              cellSize: widget.cellSize,
              twinkles: _twinkles,
              now: () => _clock.elapsedMilliseconds,
            ),
          ),
        );
      },
    );
  }
}

class _Twinkle {
  const _Twinkle({
    required this.col,
    required this.row,
    required this.start,
    required this.duration,
    required this.bright,
  });

  final int col;
  final int row;
  final int start;
  final int duration;
  final bool bright;

  /// 0 -> menyala (35%) -> tahan -> padam (100%)
  double opacityAt(int now) {
    final p = (now - start) / duration;
    if (p <= 0 || p >= 1) return 0;
    if (p < 0.35) return Curves.easeInOut.transform(p / 0.35);
    if (p < 0.65) return 1;
    return Curves.easeInOut.transform((1 - p) / 0.35);
  }
}

class _TilesPainter extends CustomPainter {
  _TilesPainter({
    required Listenable repaint,
    required this.cellSize,
    required this.twinkles,
    required this.now,
  }) : super(repaint: repaint);

  final double cellSize;
  final List<_Twinkle> twinkles;
  final int Function() now;

  @override
  void paint(Canvas canvas, Size size) {
    final time = now();
    final fill = Paint();
    for (final t in twinkles) {
      final opacity = t.opacityAt(time);
      if (opacity <= 0) continue;
      final base = t.bright ? SplashColors.tileBright : SplashColors.tile;
      fill.color = base.withValues(alpha: opacity);
      canvas.drawRect(
        Rect.fromLTWH(t.col * cellSize, t.row * cellSize, cellSize, cellSize),
        fill,
      );
    }

    final line = Paint()
      ..color = SplashColors.gridLine
      ..strokeWidth = 1;
    for (var x = cellSize; x < size.width; x += cellSize) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
    }
    for (var y = cellSize; y < size.height; y += cellSize) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
  }

  @override
  bool shouldRepaint(_TilesPainter oldDelegate) => true;
}

/// Tepi layar sedikit lebih gelap supaya logo di tengah lebih menonjol.
class _Vignette extends StatelessWidget {
  const _Vignette();

  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            radius: 1.1,
            colors: [Color(0x00284637), Color(0x8C14261D)],
            stops: [0.35, 1],
          ),
        ),
      ),
    );
  }
}

/// Tiga titik (krem, emas, merah marun) yang memantul bergantian.
class _LoadingDots extends StatelessWidget {
  const _LoadingDots({required this.animation});

  final Animation<double> animation;

  static const _colors = [
    SplashColors.cream,
    SplashColors.gold,
    SplashColors.maroon,
  ];

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, _) => Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < 3; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: Transform.translate(
                  offset: Offset(0, _bounce(animation.value - i * 0.15)),
                  child: Container(
                    width: 11,
                    height: 11,
                    decoration: BoxDecoration(
                      color: _colors[i],
                      shape: BoxShape.circle,
                      border: i == 2
                          ? Border.all(color: SplashColors.cream, width: 2)
                          : null,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Naik di 40% siklus, kembali diam di 80%-100%.
  double _bounce(double value) {
    final p = value % 1;
    if (p >= 0.8) return 0;
    final half = p < 0.4 ? p / 0.4 : (0.8 - p) / 0.4;
    return -10 * Curves.easeInOut.transform(half);
  }
}
