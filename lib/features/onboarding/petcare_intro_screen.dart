import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/localization/locale_provider.dart';
import '../../core/router/app_routes.dart';
import '../auth/petcare_auth.dart';
import '../auth/account_destination.dart';
import '../owner/owner_session.dart';

const _brand = Color(0xFFBE462D);
const _cream = Color(0xFFFAF8F5);
const _ink = Color(0xFF351D15);
const _seenKey = 'petcare_onboarding_completed_v1';
const _assetRoot = 'assets/images/petcare_intro/';

class PetCareSplashScreen extends StatefulWidget {
  const PetCareSplashScreen({super.key});
  @override
  State<PetCareSplashScreen> createState() => _PetCareSplashScreenState();
}

class _PetCareSplashScreenState extends State<PetCareSplashScreen> {
  bool _started = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final reduced = MediaQuery.of(context).disableAnimations;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _open(reduced);
    });
  }

  Future<void> _open(bool reduced) async {
    final delay = Future<void>.delayed(
      Duration(milliseconds: reduced ? 0 : 1800),
    );
    var seen = false;
    OwnerSession? activeSession;
    try {
      final prefs = await SharedPreferences.getInstance();
      seen = prefs.getBool(_seenKey) ?? false;
    } catch (error) {
      debugPrint('PetCare onboarding preference: $error');
    }
    try {
      activeSession = await PetCareAuth.restore();
    } catch (error) {
      debugPrint('PetCare local startup restore: $error');
    }
    await delay;
    if (!mounted) return;
    if (activeSession != null) {
      context.go(
        accountDestination(activeSession),
        extra: activeSession,
      );
    } else {
      context.go(seen ? AppRoutes.signIn : AppRoutes.onboarding);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.of(context).disableAnimations;
    final w = MediaQuery.sizeOf(context).width;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: _brand,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: _brand,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              top: 60,
              left: -w * .13,
              child: _Paw(size: w * .48, angle: -.45),
            ),
            Positioned(
              bottom: 44,
              right: -w * .10,
              child: _Paw(size: w * .47, angle: -.45),
            ),
            Center(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: reduced ? 1.0 : 0.0, end: 1.0),
                duration: Duration(milliseconds: reduced ? 0 : 600),
                curve: Curves.easeOutCubic,
                builder: (context, t, child) => Opacity(
                  opacity: t,
                  child: Transform.scale(scale: .93 + .07 * t, child: child),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      '${_assetRoot}petcare_mark.png',
                      width: math.min(w * .38, 170),
                      filterQuality: FilterQuality.high,
                      semanticLabel: 'PetCare logo',
                    ),
                    const SizedBox(height: 12),
                    Text.rich(
                      TextSpan(
                        children: const [
                          TextSpan(
                            text: 'Pet',
                            style: TextStyle(color: _cream),
                          ),
                          TextSpan(
                            text: 'Care',
                            style: TextStyle(color: Color(0xFFFFBD90)),
                          ),
                        ],
                      ),
                      style: TextStyle(
                        fontSize: math.min(w * .13, 54),
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1.9,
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

class _Paw extends StatelessWidget {
  const _Paw({required this.size, required this.angle});
  final double size;
  final double angle;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Transform.rotate(
      angle: angle,
      child: CustomPaint(size: Size.square(size), painter: const _PawPainter()),
    ),
  );
}

class _PawPainter extends CustomPainter {
  const _PawPainter();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    final p = Paint()..color = const Color(0x30FFDEBF);
    void toe(double x, double y, double r) {
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(r);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 21, height: 29),
        p,
      );
      canvas.restore();
    }

    toe(15, 40, -.60);
    toe(36, 20, -.23);
    toe(64, 20, .23);
    toe(85, 40, .60);
    final pad = Path()
      ..moveTo(50, 42)
      ..cubicTo(38, 42, 32, 57, 19, 69)
      ..cubicTo(5, 90, 26, 99, 44, 90)
      ..cubicTo(49, 87, 51, 87, 56, 90)
      ..cubicTo(74, 99, 95, 90, 81, 69)
      ..cubicTo(68, 57, 62, 42, 50, 42)
      ..close();
    canvas.drawPath(pad, p);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PawPainter oldDelegate) => false;
}

class PetCareOnboardingScreen extends ConsumerStatefulWidget {
  const PetCareOnboardingScreen({super.key});
  @override
  ConsumerState<PetCareOnboardingScreen> createState() =>
      _PetCareOnboardingScreenState();
}

class _PetCareOnboardingScreenState
    extends ConsumerState<PetCareOnboardingScreen> {
  final _pager = PageController();
  int _page = 0;
  bool _finishing = false;
  static const _pages = [
    _IntroPage(
      'Welcome to\nPetCare',
      'A happier, healthier\nlife for your pet.',
      'مرحبًا بك في\nPetCare',
      'حياة أسعد وأكثر صحة لحيوانك الأليف.',
      'onboarding_01.png',
      Color(0xFFB34526),
      .18,
    ),
    _IntroPage(
      'Find\ntrusted\ncare',
      'Book vet visits and\ntraining with ease.',
      'رعاية موثوقة\nلحيوانك الأليف',
      'احجز زيارات الطبيب البيطري والتدريب بسهولة.',
      'onboarding_02.png',
      Color(0xFFF8F0E8),
      .18,
    ),
    _IntroPage(
      'Everything\nfor your\npet',
      'Shop, adopt and\ndiscover AI\nassistance.',
      'كل ما يحتاجه\nحيوانك الأليف',
      'تسوّق وتبنَّ واكتشف المساعدة بالذكاء الاصطناعي.',
      'onboarding_03.png',
      Color(0xFFF2DCCD),
      .18,
    ),
  ];
  @override
  void dispose() {
    _pager.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_finishing) return;
    setState(() => _finishing = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_seenKey, true);
    } catch (e) {
      debugPrint('PetCare onboarding save: $e');
    }
    if (mounted) context.go(AppRoutes.signIn);
  }

  void _next() {
    if (_page == 2) {
      _finish();
      return;
    }
    if (!_pager.hasClients) return;
    final reduced = MediaQuery.of(context).disableAnimations;
    if (reduced) {
      _pager.jumpToPage(_page + 1);
    } else {
      _pager.nextPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = ref.watch(localeProvider).languageCode == 'ar';
    final first = _page == 0;
    final current = _pages[_page];
    final foreground = first ? _cream : _ink;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (first ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: current.background,
            systemNavigationBarIconBrightness: first
                ? Brightness.light
                : Brightness.dark,
          ),
      child: Scaffold(
        backgroundColor: current.background,
        body: LayoutBuilder(
          builder: (context, c) {
            final w = c.maxWidth;
            final h = c.maxHeight;
            final safe = MediaQuery.paddingOf(context);
            final scale = math
                .min(w / 390, h / 790)
                .clamp(.65, 1.12)
                .toDouble();
            final margin = math.max(18.0, w * .065);
            final buttonH = math.max(48.0, 57 * scale);
            final buttonBottom = safe.bottom + 23 * scale;
            return Stack(
              children: [
                Positioned.fill(
                  child: PageView.builder(
                    controller: _pager,
                    itemCount: _pages.length,
                    onPageChanged: (value) => setState(() => _page = value),
                    itemBuilder: (context, i) {
                      final p = _pages[i];
                      final fg = i == 0 ? _cream : _ink;
                      return ColoredBox(
                        color: p.background,
                        child: Stack(
                          children: [
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: h * p.photoBottom,
                              child: Image.asset(
                                '$_assetRoot${p.asset}',
                                fit: BoxFit.fitWidth,
                                filterQuality: FilterQuality.high,
                                excludeFromSemantics: true,
                              ),
                            ),
                            Positioned(
                              left: margin,
                              right: margin,
                              top: math.max(safe.top + 50 * scale, h * .13),
                              child: Column(
                                crossAxisAlignment: ar
                                    ? CrossAxisAlignment.end
                                    : CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    ar ? p.arTitle : p.title,
                                    textAlign: ar
                                        ? TextAlign.right
                                        : TextAlign.left,
                                    style: TextStyle(
                                      color: fg,
                                      fontSize: (ar ? 37 : 46) * scale,
                                      fontWeight: FontWeight.w800,
                                      height: 1.04,
                                      letterSpacing: ar ? 0 : -1.55 * scale,
                                    ),
                                  ),
                                  SizedBox(height: 19 * scale),
                                  ConstrainedBox(
                                    constraints: BoxConstraints(
                                      maxWidth: w * .58,
                                    ),
                                    child: Text(
                                      ar ? p.arBody : p.body,
                                      textAlign: ar
                                          ? TextAlign.right
                                          : TextAlign.left,
                                      style: TextStyle(
                                        color: fg,
                                        fontSize: 21 * scale,
                                        height: 1.35,
                                        fontWeight: FontWeight.w400,
                                      ),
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
                Positioned(
                  top: safe.top + 4,
                  right: margin - 8,
                  child: TextButton(
                    key: const Key('onboarding_skip'),
                    onPressed: _finishing ? null : _finish,
                    style: TextButton.styleFrom(
                      foregroundColor: first ? _cream : _brand,
                    ),
                    child: Text(
                      ar ? 'تخطي' : 'Skip',
                      style: TextStyle(
                        fontSize: 16 * scale,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: safe.top + 4,
                  left: margin - 8,
                  child: IconButton(
                    key: const Key('language_button'),
                    tooltip: ar ? 'Switch to English' : 'التبديل إلى العربية',
                    onPressed: () =>
                        ref.read(localeProvider.notifier).toggleLanguage(),
                    icon: Icon(
                      Icons.translate_rounded,
                      color: foreground,
                      size: 20,
                    ),
                  ),
                ),
                Positioned(
                  left: margin,
                  right: margin,
                  bottom: buttonBottom + buttonH + 22 * scale,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      3,
                      (i) => Padding(
                        padding: EdgeInsets.symmetric(horizontal: 4 * scale),
                        child: Container(
                          width: 12 * scale,
                          height: 12 * scale,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i == _page
                                ? (first ? _cream : _brand)
                                : (first
                                      ? const Color(0xFFDB9F80)
                                      : const Color(0xFFE4BCA5)),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: margin,
                  right: margin,
                  bottom: buttonBottom,
                  child: SizedBox(
                    height: buttonH,
                    child: FilledButton(
                      key: Key(
                        _page == 2 ? 'get_started_button' : 'onboarding_next',
                      ),
                      onPressed: _finishing ? null : _next,
                      style: FilledButton.styleFrom(
                        backgroundColor: first ? _cream : _brand,
                        foregroundColor: first ? _brand : Colors.white,
                        shape: const StadiumBorder(),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              _page == 2
                                  ? (ar ? 'ابدأ الآن' : 'Get started')
                                  : (ar ? 'التالي' : 'Next'),
                              style: TextStyle(
                                fontSize: 21 * scale,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          SizedBox(width: 12 * scale),
                          Icon(Icons.arrow_forward_rounded, size: 24 * scale),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _IntroPage {
  const _IntroPage(
    this.title,
    this.body,
    this.arTitle,
    this.arBody,
    this.asset,
    this.background,
    this.photoBottom,
  );
  final String title, body, arTitle, arBody, asset;
  final Color background;
  final double photoBottom;
}
