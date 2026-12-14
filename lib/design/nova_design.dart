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

class NovaBottomNav extends StatefulWidget {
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
  State<NovaBottomNav> createState() => _NovaBottomNavState();
}

class _NovaBottomNavState extends State<NovaBottomNav>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
    lowerBound: .92,
    upperBound: 1,
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 9),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: SizedBox(
            height: 88,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Floating frosted-glass dock. The centre orb sits above it.
                Positioned(
                  left: 0,
                  right: 0,
                  top: 17,
                  bottom: 0,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(27),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(0xE6090912),
                          borderRadius: BorderRadius.circular(27),
                          border: Border.all(color: Colors.white.withOpacity(.11)),
                          boxShadow: [
                            BoxShadow(
                              color: NovaColors.violet.withOpacity(.13),
                              blurRadius: 30,
                              spreadRadius: -7,
                            ),
                            const BoxShadow(
                              color: Color(0x99000000),
                              blurRadius: 28,
                              offset: Offset(0, 12),
                            ),
                          ],
                        ),
                        child: Stack(
                          children: [
                            Positioned(
                              top: 0,
                              left: 30,
                              right: 30,
                              child: Container(
                                height: 1,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Colors.transparent,
                                      Colors.white.withOpacity(.28),
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              left: 0,
                              right: 0,
                              top: 0,
                              bottom: 0,
                              child: IgnorePointer(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        NovaColors.violet.withOpacity(.045),
                                        Colors.transparent,
                                        NovaColors.cyan.withOpacity(.045),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 7,
                  right: 7,
                  top: 26,
                  bottom: 2,
                  child: Row(
                    children: List.generate(NovaBottomNav._items.length, (index) {
                      final item = NovaBottomNav._items[index];
                      if (index == 2) {
                        return Expanded(
                          child: Semantics(
                            button: true,
                            label: 'Create',
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => widget.onSelected(index),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  const SizedBox(height: 28),
                                  Text(
                                    item.$2,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: .35,
                                    ),
                                  ),
                                  const SizedBox(height: 7),
                                ],
                              ),
                            ),
                          ),
                        );
                      }
                      return Expanded(
                        child: _buildItem(
                          index: index,
                          icon: item.$1,
                          label: item.$2,
                          active: widget.selectedIndex == index,
                        ),
                      );
                    }),
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: AnimatedBuilder(
                      animation: _pulse,
                      builder: (context, child) => Transform.scale(
                        scale: _pulse.value,
                        child: child,
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => widget.onSelected(2),
                          child: Container(
                            width: 59,
                            height: 59,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Color(0xFF9B70FF),
                                  NovaColors.violet,
                                  Color(0xFF6D4AE8),
                                  NovaColors.cyan,
                                ],
                                stops: [0, .38, .72, 1],
                              ),
                              border: Border.all(
                                color: Colors.white.withOpacity(.32),
                                width: 1.2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: NovaColors.violet.withOpacity(.48),
                                  blurRadius: 22,
                                  spreadRadius: 1,
                                ),
                                BoxShadow(
                                  color: NovaColors.cyan.withOpacity(.22),
                                  blurRadius: 30,
                                  offset: const Offset(5, 7),
                                ),
                                const BoxShadow(
                                  color: Color(0x66000000),
                                  blurRadius: 12,
                                  offset: Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Positioned(
                                  top: 6,
                                  left: 12,
                                  child: Container(
                                    width: 24,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(20),
                                      color: Colors.white.withOpacity(.24),
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.add_rounded,
                                  color: Colors.white,
                                  size: 31,
                                  shadows: [
                                    Shadow(color: Colors.white54, blurRadius: 12),
                                    Shadow(color: NovaColors.cyan, blurRadius: 18),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _buildItem({
    required int index,
    required IconData icon,
    required String label,
    required bool active,
  }) {
    return Semantics(
      button: true,
      selected: active,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => widget.onSelected(index),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
            padding: const EdgeInsets.symmetric(vertical: 7),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: active
                  ? LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        NovaColors.violet.withOpacity(.34),
                        NovaColors.purple.withOpacity(.16),
                        NovaColors.cyan.withOpacity(.23),
                      ],
                    )
                  : null,
              border: active
                  ? Border.all(color: Colors.white.withOpacity(.13))
                  : null,
              boxShadow: active
                  ? [
                      BoxShadow(
                        color: NovaColors.violet.withOpacity(.20),
                        blurRadius: 17,
                        spreadRadius: -5,
                      ),
                    ]
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedScale(
                  scale: active ? 1.08 : 1,
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutBack,
                  child: Icon(
                    icon,
                    size: 21,
                    color: active ? Colors.white : Colors.white.withOpacity(.58),
                    shadows: active
                        ? const [
                            Shadow(color: NovaColors.violet, blurRadius: 12),
                            Shadow(color: NovaColors.cyan, blurRadius: 16),
                          ]
                        : null,
                  ),
                ),
                const SizedBox(height: 4),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 220),
                  style: TextStyle(
                    fontSize: 9,
                    letterSpacing: .25,
                    fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                    color: active ? Colors.white : Colors.white.withOpacity(.53),
                  ),
                  child: Text(label, maxLines: 1),
                ),
                const SizedBox(height: 2),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: active ? 15 : 0,
                  height: 2,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    gradient: const LinearGradient(
                      colors: [NovaColors.violet, NovaColors.cyan],
                    ),
                    boxShadow: active
                        ? [
                            BoxShadow(
                              color: NovaColors.cyan.withOpacity(.65),
                              blurRadius: 8,
                            ),
                          ]
                        : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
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
