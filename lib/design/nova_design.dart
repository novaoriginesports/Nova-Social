import 'dart:ui';
import 'package:flutter/material.dart';

class NovaColors {
  static const obsidian = Color(0xFF0A0A0F);
  static const deep = Color(0xFF05050A);
  static const panel = Color(0xFF11111B);
  static const violet = Color(0xFF8B5CF6);
  static const purple = Color(0xFFA855F7);
  static const cyan = Color(0xFF06B6D4);
  static const cyanBright = Color(0xFF22D3EE);
  static const pink = Color(0xFFEC4899);
  static const muted = Color(0xFF9292A7);
  static const line = Color(0x22FFFFFF);
  static const gradient = [violet, purple, cyan];
}

class NovaBackdrop extends StatelessWidget {
  const NovaBackdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const DecoratedBox(decoration: BoxDecoration(color: NovaColors.obsidian)),
      Positioned(top: -150, left: -100, child: _orb(290, NovaColors.violet.withOpacity(.16))),
      Positioned(top: 240, right: -170, child: _orb(320, NovaColors.cyan.withOpacity(.10))),
      Positioned(bottom: -190, left: 20, child: _orb(300, NovaColors.pink.withOpacity(.07))),
      child,
    ],
  );

  Widget _orb(double size, Color color) => ImageFiltered(
    imageFilter: ImageFilter.blur(sigmaX: 75, sigmaY: 75),
    child: Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, color: color)),
  );
}

class NovaGlassCard extends StatelessWidget {
  const NovaGlassCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.radius = 24, this.borderColor});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(.045),
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: borderColor ?? Colors.white.withOpacity(.09)),
          boxShadow: [BoxShadow(color: NovaColors.violet.withOpacity(.055), blurRadius: 28, spreadRadius: -8)],
        ),
        child: child,
      ),
    ),
  );
}

class NovaGradientButton extends StatelessWidget {
  const NovaGradientButton({super.key, required this.label, required this.onPressed, this.icon, this.compact = false});
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(colors: NovaColors.gradient),
      borderRadius: BorderRadius.circular(18),
      boxShadow: [BoxShadow(color: NovaColors.violet.withOpacity(.24), blurRadius: 22, offset: const Offset(0, 7))],
    ),
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onPressed,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: compact ? 15 : 20, vertical: compact ? 11 : 15),
          child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
            if (icon != null) ...[Icon(icon, size: 18, color: Colors.white), const SizedBox(width: 8)],
            Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, letterSpacing: .2)),
          ]),
        ),
      ),
    ),
  );
}

class NovaBrand extends StatelessWidget {
  const NovaBrand({super.key, this.compact = false});
  final bool compact;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(
      width: compact ? 32 : 38, height: compact ? 32 : 38,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: NovaColors.gradient),
        boxShadow: [BoxShadow(color: NovaColors.violet.withOpacity(.30), blurRadius: 18)],
      ),
      child: Icon(Icons.bolt_rounded, color: Colors.white, size: compact ? 20 : 24),
    ),
    const SizedBox(width: 10),
    Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      const Text('NOVA', style: TextStyle(fontSize: 18, height: 1, letterSpacing: 2.4, fontWeight: FontWeight.w900, color: Colors.white)),
      const SizedBox(height: 4),
      Text('SOCIAL UNIVERSE', style: TextStyle(fontSize: 8, letterSpacing: 1.8, fontWeight: FontWeight.w800, color: NovaColors.cyanBright.withOpacity(.95))),
    ]),
  ]);
}

class NovaSectionHeading extends StatelessWidget {
  const NovaSectionHeading({super.key, required this.title, this.subtitle, this.trailing});
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900, letterSpacing: -.8, color: Colors.white)),
      if (subtitle != null) ...[const SizedBox(height: 4), Text(subtitle!, style: const TextStyle(fontSize: 12, color: NovaColors.muted))],
    ])),
    if (trailing != null) trailing!,
  ]);
}

class NovaBottomNav extends StatelessWidget {
  const NovaBottomNav({super.key, required this.selectedIndex, required this.onSelected});
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  static const _items = [
    (Icons.home_rounded, 'Home'),
    (Icons.explore_rounded, 'Explore'),
    (Icons.add_rounded, 'Create'),
    (Icons.play_circle_outline_rounded, 'Reels'),
    (Icons.person_rounded, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: NovaGlassCard(
        radius: 25,
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 7),
        child: Row(children: List.generate(_items.length, (i) {
          final active = selectedIndex == i;
          final item = _items[i];
          return Expanded(child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onSelected(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(17),
                gradient: active ? LinearGradient(colors: [NovaColors.violet.withOpacity(.25), NovaColors.cyan.withOpacity(.12)]) : null,
                border: active ? Border.all(color: NovaColors.violet.withOpacity(.28)) : null,
              ),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                if (i == 2)
                  Container(
                    width: 38, height: 34,
                    decoration: BoxDecoration(gradient: const LinearGradient(colors: NovaColors.gradient), borderRadius: BorderRadius.circular(13), boxShadow: [BoxShadow(color: NovaColors.violet.withOpacity(.35), blurRadius: 14)]),
                    child: const Icon(Icons.add_rounded, color: Colors.white, size: 24),
                  )
                else Icon(item.$1, size: 21, color: active ? NovaColors.cyanBright : Colors.white54),
                const SizedBox(height: 4),
                Text(item.$2, style: TextStyle(fontSize: 9, fontWeight: active ? FontWeight.w800 : FontWeight.w500, color: active ? Colors.white : Colors.white54)),
              ]),
            ),
          ));
        })),
      ),
    ),
  );
}

class NovaSkeleton extends StatefulWidget {
  const NovaSkeleton({super.key, this.height = 140, this.radius = 22});
  final double height;
  final double radius;
  @override
  State<NovaSkeleton> createState() => _NovaSkeletonState();
}
class _NovaSkeletonState extends State<NovaSkeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();
  @override
  void dispose() { _controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (_, __) => Container(
      height: widget.height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(widget.radius),
        gradient: LinearGradient(begin: Alignment(-1 + 2 * _controller.value, 0), end: Alignment(1 + 2 * _controller.value, 0), colors: const [Color(0xFF11111B), Color(0xFF242039), Color(0xFF11111B)]),
        border: Border.all(color: Colors.white.withOpacity(.05)),
      ),
    ),
  );
}

class NovaAnimatedNumber extends StatelessWidget {
  const NovaAnimatedNumber({super.key, required this.value, this.style});
  final int value;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween<double>(begin: 0, end: value.toDouble()),
    duration: const Duration(milliseconds: 850),
    curve: Curves.easeOutCubic,
    builder: (context, current, _) => Text(current.round().toString(), style: style ?? const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Colors.white, fontFeatures: [FontFeature.tabularFigures()])),
  );
}
