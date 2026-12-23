import 'dart:ui' as ui show ImageFilter;
import 'package:flutter/widgets.dart' as fw show ScrollMetricsNotification;
import 'package:material_ui/material_ui.dart';

const _rust = Color(0xFFBE462D);
const _muted = Color(0xFF78655D);

// One raised destination, with a notch that follows the selected tab.
class PetCareGlassDock extends StatelessWidget {
  const PetCareGlassDock({super.key, required this.selected, required this.onSelect, required this.icons, required this.labels, this.keyPrefix = 'owner', this.tabKeys});
  final int selected;
  final ValueChanged<int>? onSelect;
  final List<IconData> icons;
  final List<String> labels;
  final String keyPrefix;
  final List<Key>? tabKeys;
  static const _motion = Duration(milliseconds: 220);

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(10, 2, 10, 7),
      child: SizedBox(
        height: 98,
        child: Stack(
          fit: StackFit.expand,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween<double>(end: selected.toDouble()),
              duration: _motion,
              curve: Curves.easeOutCubic,
              builder: (context, position, _) => Stack(
                fit: StackFit.expand,
                children: [
                  IgnorePointer(
                    child: CustomPaint(painter: _GlassDockShadow(position)),
                  ),
                  ClipPath(
                    clipper: _GlassDockClipper(position),
                    child: BackdropFilter(
                      key: Key('${keyPrefix}_glass_dock'),
                      filter: ui.ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                      child: const ColoredBox(color: Color(0xD9FFFFFF)),
                    ),
                  ),
                  IgnorePointer(
                    child: CustomPaint(painter: _GlassDockBorder(position)),
                  ),
                ],
              ),
            ),
            Material(
              color: Colors.transparent,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < labels.length; i++)
                    Expanded(
                      child: Semantics(
                        key: Key('${keyPrefix}_glass_semantics_$i'),
                        selected: i == selected,
                        button: true,
                        child: InkWell(
                          key: tabKeys?[i] ?? Key('${keyPrefix}_tab_$i'),
                          borderRadius: BorderRadius.circular(20),
                          onTap: onSelect == null ? null : () => onSelect!(i),
                          child: Stack(
                            alignment: Alignment.topCenter,
                            children: [
                              AnimatedPositioned(
                                duration: _motion,
                                curve: Curves.easeOutCubic,
                                top: i == selected ? 0 : 32,
                                left: 0,
                                right: 0,
                                child: Center(
                                  child: AnimatedContainer(
                                    key: Key('${keyPrefix}_glass_icon_$i'),
                                    duration: _motion,
                                    curve: Curves.easeOutCubic,
                                    width: i == selected ? 54 : 44,
                                    height: i == selected ? 54 : 34,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(28),
                                      gradient: i == selected
                                          ? const LinearGradient(
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                              colors: [
                                                Color(0xFFFFF7F1),
                                                Color(0xFFF2CDBB),
                                              ],
                                            )
                                          : null,
                                      border: Border.all(
                                        color: i == selected
                                            ? Colors.white
                                            : Colors.transparent,
                                        width: 1.5,
                                      ),
                                      boxShadow: i == selected
                                          ? const [
                                              BoxShadow(
                                                color: Color(0x2630241F),
                                                blurRadius: 8,
                                                offset: Offset(0, 3),
                                              ),
                                            ]
                                          : const [],
                                    ),
                                    child: Icon(
                                      icons[i],
                                      size: i == selected ? 29 : 25,
                                      color: i == selected ? _rust : _muted,
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                left: 1,
                                right: 1,
                                bottom: 13,
                                child: AnimatedDefaultTextStyle(
                                  duration: _motion,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: i == selected ? _rust : _muted,
                                    fontWeight: i == selected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                  child: Text(
                                    labels[i],
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                          ),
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
  );
}

Path _glassDockPath(Size size, double position) {
  final w = size.width;
  final h = size.height;
  final x = w * (position + .5) / 5;
  const top = 28.0;
  const r = 23.0;
  // At the outer destinations, shorten the shoulder to avoid a self-crossing path.
  final left = (x - 34).clamp(0.0, w).toDouble();
  final right = (x + 34).clamp(0.0, w).toDouble();
  final leftRadius = left.clamp(0.0, r).toDouble();
  final rightRadius = (w - right).clamp(0.0, r).toDouble();
  return Path()
    ..moveTo(leftRadius, top)
    ..lineTo(left, top)
    ..cubicTo(left + 8, top, x - 30, 59, x, 59)
    ..cubicTo(x + 30, 59, right - 8, top, right, top)
    ..lineTo(w - rightRadius, top)
    ..quadraticBezierTo(w, top, w, top + rightRadius)
    ..lineTo(w, h - r)
    ..quadraticBezierTo(w, h, w - r, h)
    ..lineTo(r, h)
    ..quadraticBezierTo(0, h, 0, h - r)
    ..lineTo(0, top + leftRadius)
    ..quadraticBezierTo(0, top, leftRadius, top)
    ..close();
}

class _GlassDockClipper extends CustomClipper<Path> {
  const _GlassDockClipper(this.position);
  final double position;
  @override
  Path getClip(Size size) => _glassDockPath(size, position);
  @override
  bool shouldReclip(covariant _GlassDockClipper oldClipper) =>
      oldClipper.position != position;
}

class _GlassDockShadow extends CustomPainter {
  const _GlassDockShadow(this.position);
  final double position;
  @override
  void paint(Canvas canvas, Size size) => canvas.drawShadow(
    _glassDockPath(size, position),
    const Color(0x4430241F),
    4,
    true,
  );
  @override
  bool shouldRepaint(covariant _GlassDockShadow oldDelegate) =>
      oldDelegate.position != position;
}

class _GlassDockBorder extends CustomPainter {
  const _GlassDockBorder(this.position);
  final double position;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      _glassDockPath(size, position),
      Paint()
        ..color = const Color(0xCFFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
  }

  @override
  bool shouldRepaint(covariant _GlassDockBorder oldDelegate) =>
      oldDelegate.position != position;
}

class PetCareDockLayout extends StatefulWidget {
  const PetCareDockLayout({super.key,
    required this.content,
    required this.navigation,
    this.resetToken,
  });
  final Widget content, navigation;
  final Object? resetToken;
  @override
  State<PetCareDockLayout> createState() => PetCareDockLayoutState();
}

class PetCareDockLayoutState extends State<PetCareDockLayout> {
  bool _visible = true;
  bool _nextVisible = true;
  bool _scheduled = false;
  double _travel = 0;
  bool _routeWasCurrent = true;

  void _resetVisibility() {
    _travel = 0;
    _visible = true;
    _nextVisible = true;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final current = ModalRoute.of(context)?.isCurrent ?? true;
    if (current && !_routeWasCurrent) _resetVisibility();
    _routeWasCurrent = current;
  }

  @override
  void didUpdateWidget(covariant PetCareDockLayout oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.resetToken != widget.resetToken) {
      _resetVisibility();
    }
  }

  void _request(bool visible) {
    _nextVisible = visible;
    if (_scheduled || _visible == visible) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (mounted && _visible != _nextVisible) {
        setState(() => _visible = _nextVisible);
      }
    });
  }

  bool _onScroll(ScrollUpdateNotification notification) {
    if (notification.depth != 0 || notification.metrics.axis != Axis.vertical) {
      return false;
    }
    final delta = notification.scrollDelta ?? 0;
    if (notification.metrics.pixels <= notification.metrics.minScrollExtent) {
      _travel = 0;
      _request(true);
      return false;
    }
    if (notification.dragDetails == null || delta == 0) return false;
    if (_travel.sign != delta.sign) _travel = 0;
    _travel += delta;
    if (_travel.abs() >= 12) {
      _request(_travel < 0);
      _travel = 0;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final show = _visible && MediaQuery.viewInsetsOf(context).bottom == 0;
    return Stack(
      fit: StackFit.expand,
      children: [
        NotificationListener<fw.ScrollMetricsNotification>(
          onNotification: (notification) {
            if (notification.depth == 0 &&
                notification.metrics.axis == Axis.vertical &&
                notification.metrics.maxScrollExtent <=
                    notification.metrics.minScrollExtent) {
              _request(true);
            }
            return false;
          },
          child: NotificationListener<ScrollUpdateNotification>(
            onNotification: _onScroll,
            child: widget.content,
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: IgnorePointer(
            ignoring: !show,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) => SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 1.2),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
              child: show ? widget.navigation : const SizedBox.shrink(),
            ),
          ),
        ),
      ],
    );
  }
}

