import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/localization/locale_provider.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_colors.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  static const photo = 'assets/images/welcome_09_full.jpg';
  static const _cream = Color(0xFFFAF8F5);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ar = ref.watch(localeProvider).languageCode == 'ar';
    final scale = (MediaQuery.sizeOf(context).width / 390)
        .clamp(0.86, 1.15)
        .toDouble();
    final headline = TextStyle(
      color: Colors.white,
      fontSize: 39 * scale,
      height: 1.10,
      fontWeight: FontWeight.w700,
      letterSpacing: ar ? 0 : -1.3,
      shadows: const [
        Shadow(color: Color(0x99000000), blurRadius: 10, offset: Offset(0, 2)),
      ],
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: _cream,
        extendBody: true,
        extendBodyBehindAppBar: true,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              photo,
              key: const Key('welcome_photo'),
              fit: BoxFit.cover,
              alignment: const Alignment(0, -0.35),
              filterQuality: FilterQuality.high,
              excludeFromSemantics: true,
              errorBuilder: (context, error, stackTrace) =>
                  const ColoredBox(color: _cream),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x42000000),
                    Color(0x00000000),
                    Color(0x00000000),
                    Color(0x30000000),
                    Color(0x70000000),
                  ],
                  stops: [0, 0.18, 0.43, 0.69, 1],
                ),
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(24 * scale, 18, 24 * scale, 25),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: (constraints.maxHeight - 43)
                          .clamp(0.0, double.infinity)
                          .toDouble(),
                    ),
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.pets_rounded,
                                color: AppColors.primary,
                                size: 27,
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: Text(
                                  'PetCare',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 23 * scale,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.6,
                                    shadows: const [
                                      Shadow(
                                        color: Color(0x99000000),
                                        blurRadius: 8,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              IconButton(
                                key: const Key('language_button'),
                                tooltip: ar
                                    ? 'Switch to English'
                                    : 'التبديل إلى العربية',
                                onPressed: () => ref
                                    .read(localeProvider.notifier)
                                    .toggleLanguage(),
                                style: IconButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  backgroundColor: Colors.transparent,
                                  fixedSize: const Size(48, 48),
                                  padding: EdgeInsets.zero,
                                ),
                                icon: const Icon(
                                  Icons.translate_rounded,
                                  size: 24,
                                  shadows: [
                                    Shadow(
                                      color: Color(0x99000000),
                                      blurRadius: 5,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 36),
                          const Spacer(),
                          Text(
                            ar ? 'أكثر من رعاية.' : 'More than care.',
                            style: headline,
                          ),
                          _WelcomeSignatureMotion(
                            rtl: ar,
                            scale: scale,
                            title: Text(
                              ar ? 'حياة أجمل.' : 'More life.',
                              key: const Key('welcome_signature'),
                              style: headline.copyWith(
                                color: const Color(0xFFF2B69D),
                                fontFamily: ar ? null : 'cursive',
                                fontStyle: ar
                                    ? FontStyle.normal
                                    : FontStyle.italic,
                                fontWeight: ar
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                fontSize: (ar ? 39 : 46) * scale,
                                letterSpacing: ar ? 0 : -0.7,
                                height: 1.16,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            ar
                                ? 'رعاية أفضل كل يوم تبدأ من هنا.'
                                : 'Better everyday care starts here.',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 15 * scale,
                              height: 1.4,
                              shadows: const [
                                Shadow(color: Color(0xCC000000), blurRadius: 8),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          FilledButton(
                            key: const Key('get_started_button'),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(0, 54),
                              shape: const StadiumBorder(),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 14,
                              ),
                            ),
                            onPressed: () => context.push(AppRoutes.onboarding),
                            child: Row(
                              children: [
                                const SizedBox(width: 20),
                                Expanded(
                                  child: Text(
                                    ar ? 'ابدأ الآن' : 'Get Started',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 20,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 7),
                          Center(
                            child: TextButton(
                              key: const Key('sign_in_button'),
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 10,
                                ),
                              ),
                              onPressed: () => context.push(AppRoutes.signIn),
                              child: Text.rich(
                                TextSpan(
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    shadows: [
                                      Shadow(
                                        color: Color(0xCC000000),
                                        blurRadius: 8,
                                      ),
                                    ],
                                  ),
                                  children: [
                                    TextSpan(
                                      text: ar
                                          ? 'عندك حساب؟ '
                                          : 'Already have an account? ',
                                    ),
                                    TextSpan(
                                      text: ar ? 'سجل الدخول' : 'Sign in',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        decoration: TextDecoration.underline,
                                        decorationColor: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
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

class WelcomeSignaturePainter extends CustomPainter {
  const WelcomeSignaturePainter({required this.progress, required this.rtl});

  final double progress;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || progress <= 0) return;
    if (rtl) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final path = Path()
      ..moveTo(size.width * 0.025, size.height * 0.78)
      ..cubicTo(
        size.width * 0.29,
        size.height * 0.08,
        size.width * 0.72,
        size.height * 0.06,
        size.width * 0.97,
        size.height * 0.46,
      );
    final metric = path.computeMetrics().first;
    final paint = Paint()
      ..color = const Color(0xFFF2B69D)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;
    canvas.drawPath(
      metric.extractPath(
        0,
        metric.length * progress.clamp(0.0, 1.0).toDouble(),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant WelcomeSignaturePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.rtl != rtl;
}

class _WelcomeSignatureMotion extends StatefulWidget {
  const _WelcomeSignatureMotion({
    required this.rtl,
    required this.scale,
    required this.title,
  });
  final bool rtl;
  final double scale;
  final Widget title;

  @override
  State<_WelcomeSignatureMotion> createState() =>
      _WelcomeSignatureMotionState();
}

class _WelcomeSignatureMotionState extends State<_WelcomeSignatureMotion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool? _reduceMotion;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.of(context).disableAnimations;
    if (_reduceMotion != reduced) {
      _reduceMotion = reduced;
      if (reduced) {
        _controller.stop();
        _controller.value = 1;
      } else {
        _controller.forward(from: 0);
      }
    }
  }

  void _replay() {
    if (_reduceMotion == true) {
      _controller.stop();
      _controller.value = 1;
    } else {
      _controller.forward(from: 0.1875);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _replay,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            widget.title,
            SizedBox(
              width: 154 * widget.scale,
              height: 12 * widget.scale,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) => CustomPaint(
                  key: const Key('welcome_signature_underline'),
                  painter: WelcomeSignaturePainter(
                    progress: const Interval(
                      0.1875,
                      1.0,
                      curve: Curves.easeInOutCubic,
                    ).transform(_controller.value),
                    rtl: widget.rtl,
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
