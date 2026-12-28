import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:avenlo/core/constants/app_motion.dart';

/// Normal, balanced page transitions.
///
/// Forward : starts quickly, settles gently   (easeOutCubic, 350 ms)
/// Back    : starts moving immediately         (easeInCubic,  280 ms)
/// The old page moves slightly left underneath (parallax).
abstract class AppTransitions {
  /// Pushed screens (Settings, detail pages ...): slide in from the right.
  static CustomTransitionPage<void> slide(GoRouterState s, Widget child) =>
      _page(s, child, slideIn: true);

  /// Root screens (splash -> home): fade.
  static CustomTransitionPage<void> fade(GoRouterState s, Widget child) =>
      _page(s, child, slideIn: false);

  static CustomTransitionPage<void> _page(
    GoRouterState s,
    Widget child, {
    required bool slideIn,
  }) => CustomTransitionPage<void>(
    key: s.pageKey,
    child: child,
    transitionDuration: AppMotion.pageTransition,
    reverseTransitionDuration: AppMotion.pageSwitch,
    transitionsBuilder: (context, anim, secondary, child) => _PageTransition(
      animation: anim,
      secondaryAnimation: secondary,
      slideIn: slideIn,
      child: child,
    ),
  );
}

const _slideOffset = Offset(AppMotion.pageSlideFraction, 0);
final _enter = Tween<Offset>(begin: _slideOffset, end: Offset.zero);
final _under = Tween<Offset>(begin: Offset.zero, end: -_slideOffset);

/// Holds the CurvedAnimations (so they are created once and disposed).
/// The important part: a DIFFERENT curve for going back, so back is as
/// responsive as forward. (A plain CurveTween would reuse the forward curve
/// in reverse, which makes the start of "back" feel slow.)
class _PageTransition extends StatefulWidget {
  const _PageTransition({
    required this.animation,
    required this.secondaryAnimation,
    required this.slideIn,
    required this.child,
  });

  final Animation<double> animation;
  final Animation<double> secondaryAnimation;
  final bool slideIn;
  final Widget child;

  @override
  State<_PageTransition> createState() => _PageTransitionState();
}

class _PageTransitionState extends State<_PageTransition> {
  late final CurvedAnimation _primary = CurvedAnimation(
    parent: widget.animation,
    curve: AppMotion.standardCurve,
    reverseCurve: AppMotion.reverseCurve,
  );
  late final CurvedAnimation _secondary = CurvedAnimation(
    parent: widget.secondaryAnimation,
    curve: AppMotion.standardCurve,
    reverseCurve: AppMotion.reverseCurve,
  );

  @override
  void dispose() {
    _primary.dispose();
    _secondary.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bg = Theme.of(context).scaffoldBackgroundColor;

    if (widget.slideIn) {
      return SlideTransition(
        position: _secondary.drive(_under),
        child: SlideTransition(
          position: _primary.drive(_enter),
          child: FadeTransition(
            opacity: _primary,
            child: ColoredBox(color: bg, child: widget.child),
          ),
        ),
      );
    }

    // Background stays fixed so nothing blinks between root pages.
    return ColoredBox(
      color: bg,
      child: SlideTransition(
        position: _secondary.drive(_under),
        child: FadeTransition(opacity: _primary, child: widget.child),
      ),
    );
  }
}
