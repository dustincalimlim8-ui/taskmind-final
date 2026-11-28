import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app_colors.dart';
import 'classroom_service.dart';

String initialsOf(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return (parts.first[0] + parts.last[0]).toUpperCase();
}

String fmtScore(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

Color shade(Color c, double amt) {
  final h = HSLColor.fromColor(c);
  return h.withLightness((h.lightness + amt).clamp(0.0, 1.0)).toColor();
}

List<BoxShadow> softShadow() => [
  BoxShadow(
    color: Colors.black.withValues(alpha: AppColors.isDark ? 0.30 : 0.05),
    blurRadius: 18,
    offset: const Offset(0, 6),
  ),
];

List<BoxShadow> hoverShadow() => [
  BoxShadow(
    color: Colors.black.withValues(alpha: AppColors.isDark ? 0.5 : 0.13),
    blurRadius: 30,
    offset: const Offset(0, 14),
  ),
];

BoxDecoration cardDecoration({bool shadow = false}) => BoxDecoration(
  gradient: LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      AppColors.surface.withValues(alpha: 0.96),
      AppColors.surface.withValues(alpha: 0.78),
    ],
  ),
  borderRadius: BorderRadius.circular(22),
  border: Border.all(color: AppColors.border),
  boxShadow: shadow ? softShadow() : null,
);

Future<void> openLink(BuildContext context, String raw) async {
  var url = raw.trim();
  if (!url.startsWith('http://') && !url.startsWith('https://')) {
    url = 'https://$url';
  }
  var ok = false;
  try {
    ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Could not open that link.')));
  }
}

// ───────────── Status chip ─────────────

class StatusChip extends StatelessWidget {
  final WorkStatus status;
  const StatusChip(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: status.color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: status.color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            status.label,
            style: TextStyle(
              color: status.color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────── Auto-refresh (Pending → Missing right on time) ─────────────

class MinuteTicker extends StatefulWidget {
  final Widget Function(BuildContext context, DateTime now) builder;
  const MinuteTicker({super.key, required this.builder});

  @override
  State<MinuteTicker> createState() => _MinuteTickerState();
}

class _MinuteTickerState extends State<MinuteTicker> {
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, DateTime.now());
}

// ───────────── Hover + motion ─────────────

class HoverLift extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double radius;
  final double lift;
  const HoverLift({
    super.key,
    required this.child,
    this.onTap,
    this.radius = 18,
    this.lift = 4,
  });

  @override
  State<HoverLift> createState() => _HoverLiftState();
}

class _HoverLiftState extends State<HoverLift> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(widget.radius);
    return MouseRegion(
      cursor: widget.onTap == null
          ? MouseCursor.defer
          : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, _hover ? -widget.lift : 0, 0),
          decoration: BoxDecoration(
            borderRadius: r,
            boxShadow: _hover ? hoverShadow() : softShadow(),
          ),
          child: ClipRRect(borderRadius: r, child: widget.child),
        ),
      ),
    );
  }
}

/// A card that lifts on hover. Put a ListTile / Row inside.
class HoverCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry margin;
  const HoverCard({
    super.key,
    required this.child,
    this.onTap,
    this.margin = const EdgeInsets.only(bottom: 12),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin,
      child: HoverLift(
        onTap: onTap,
        child: Container(decoration: cardDecoration(), child: child),
      ),
    );
  }
}

class FadeSlideIn extends StatelessWidget {
  final Widget child;
  final int index;
  const FadeSlideIn({super.key, required this.child, this.index = 0});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 380 + index.clamp(0, 8) * 70),
      curve: Curves.easeOutCubic,
      builder: (context, v, ch) => Opacity(
        opacity: v.clamp(0.0, 1.0),
        child: Transform.translate(offset: Offset(0, (1 - v) * 18), child: ch),
      ),
      child: child,
    );
  }
}

// ───────────── Banner with pattern ─────────────

class ClassBanner extends StatelessWidget {
  final Color color;
  final Widget child;
  final double? height;
  final double radius;
  const ClassBanner({
    super.key,
    required this.color,
    required this.child,
    this.height,
    this.radius = 20,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [shade(color, -0.07), shade(color, 0.07)],
        ),
      ),
      child: CustomPaint(painter: _PatternPainter(), child: child),
    );
  }
}

class _PatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final a = Paint()..color = Colors.white.withValues(alpha: 0.10);
    final b = Paint()..color = Colors.white.withValues(alpha: 0.07);
    canvas.drawCircle(
      Offset(size.width * 0.92, size.height * 0.1),
      size.height * 0.55,
      a,
    );
    canvas.drawCircle(
      Offset(size.width * 0.72, size.height * 1.1),
      size.height * 0.7,
      b,
    );
    canvas.drawCircle(
      Offset(size.width * 0.04, size.height * 1.15),
      size.height * 0.45,
      a,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String text;
  const EmptyState({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.brandSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 34, color: AppColors.brand),
            ),
            const SizedBox(height: 14),
            Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMuted, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}
