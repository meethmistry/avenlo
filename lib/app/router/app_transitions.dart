import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Normal, balanced page transitions.
///
/// Forward : starts quickly, settles gently   (easeOutCubic, 350 ms)
/// Back    : starts moving immediately         (easeInCubic,  280 ms)
/// The old page moves slightly left underneath (parallax).
abstract class AppTransitions {
  static const _in = Duration(milliseconds: 350);
  static const _out = Duration(milliseconds: 280);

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
  }) =>
      CustomTransitionPage<void>(
        key: s.pageKey,
        child: child,
        transitionDuration: _in,
        reverseTransitionDuration: _out,
        transitionsBuilder: (context, anim, secondary, child) => _PageTransition(
          animation: anim,
          secondaryAnimation: secondary,
          slideIn: slideIn,
          child: child,
        ),
      );
}

final _enter = Tween<Offset>(begin: const Offset(0.2, 0), end: Offset.zero);
final _under = Tween<Offset>(begin: Offset.zero, end: const Offset(-0.2, 0));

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
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );
  late final CurvedAnimation _secondary = CurvedAnimation(
    parent: widget.secondaryAnimation,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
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