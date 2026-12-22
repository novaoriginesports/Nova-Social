import 'dart:ui';

import 'package:flutter/material.dart';

/// Shared frosted surfaces. Keep blur confined to small, high-value UI layers.
class LiquidGlassSurface extends StatelessWidget {
  const LiquidGlassSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 24,
    this.blur = 16,
    this.margin,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double blur;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: shape,
        border: Border.all(color: Colors.white.withValues(alpha: .19), width: 1),
        boxShadow: [
          BoxShadow(color: const Color(0xFF9BAEFF).withValues(alpha: .09), blurRadius: 30, spreadRadius: -9),
          BoxShadow(color: const Color(0xFF8B7CFF).withValues(alpha: .055), blurRadius: 42, spreadRadius: -12, offset: const Offset(0, 12)),
        ],
      ),
      child: ClipRRect(
        borderRadius: shape,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: .17),
                  const Color(0xFFBFC5FF).withValues(alpha: .075),
                  Colors.white.withValues(alpha: .035),
                ],
                stops: const [0, .48, 1],
              ),
              border: Border(top: BorderSide(color: Colors.white.withValues(alpha: .16), width: .7)),
            ),
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

/// Ambient colour gives the app depth without expensive full-screen blur.
class LumioBackdrop extends StatelessWidget {
  const LumioBackdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(fit: StackFit.expand, children: [
      const DecoratedBox(decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [Color(0xFF111324), Color(0xFF090B13), Color(0xFF080A11)],
          stops: [0, .46, 1]),
      )),
      Positioned(top: -125, left: -95, child: _glow(const Color(0xFF8875FF), 260)),
      Positioned(top: 260, right: -155, child: _glow(const Color(0xFF3F9EB8), 280)),
      Positioned(bottom: 50, left: -170, child: _glow(const Color(0xFF7551B8), 270)),
      child,
    ]);
  }

  Widget _glow(Color color, double size) => IgnorePointer(
    child: Container(width: size, height: size,
      decoration: BoxDecoration(shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: color.withValues(alpha: .19), blurRadius: 100, spreadRadius: 28)])),
  );
}

/// Floating translucent navigation dock with a distinct create action.
class LumioBottomDock extends StatelessWidget {
  const LumioBottomDock({super.key, required this.selectedIndex, required this.onSelected});
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const _items = [
    (Icons.home_rounded, 'Home'),
    (Icons.explore_rounded, 'Explore'),
    (Icons.play_circle_outline_rounded, 'Reels'),
    (Icons.person_rounded, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(13, 0, 13, 9),
      child: LiquidGlassSurface(
        radius: 29,
        blur: 22,
        padding: const EdgeInsets.fromLTRB(7, 8, 7, 7),
        child: Row(children: [
          _item(0),
          _item(1),
          Expanded(child: Center(
            child: GestureDetector(
              onTap: () => onSelected(2),
              child: Container(
                width: 51, height: 51,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                    colors: [Color(0xFFE2E0FF), Color(0xFFA7A8FF), Color(0xFF79D9E8)]),
                  boxShadow: [BoxShadow(color: const Color(0xFF9B94FF).withValues(alpha: .38), blurRadius: 22, spreadRadius: 1)],
                ),
                child: const Icon(Icons.add_rounded, color: Color(0xFF17172A), size: 30),
              ),
            ),
          )),
          _item(3),
          _item(4),
        ]),
      ),
    );
  }

  Widget _item(int index) {
    final item = _items[index < 2 ? index : index - 1];
    final selected = selectedIndex == index;
    return Expanded(child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onSelected(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: selected ? Colors.white.withValues(alpha: .13) : Colors.transparent,
          border: selected ? Border.all(color: Colors.white.withValues(alpha: .11)) : null,
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(item.$1, size: 21, color: selected ? const Color(0xFFE3E1FF) : const Color(0xFFB9B8C9)),
          const SizedBox(height: 3),
          Text(item.$2, style: TextStyle(fontSize: 9, letterSpacing: .25,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? Colors.white : const Color(0xFFB9B8C9))),
        ]),
      ),
    ));
  }
}
