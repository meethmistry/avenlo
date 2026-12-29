import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../constants/app_insets.dart';
import '../constants/app_motion.dart';
import '../extensions/context_ext.dart';
import '../theme/app_palette.dart';

typedef AppOverlayBuilder<T> =
    Widget Function(BuildContext context, void Function([T? result]) close);

/// Shows a centered overlay widget above the current screen without pushing a
/// dialog or bottom-sheet route. Returns the value passed to `close`, or null
/// when dismissed.
Future<T?> showAppOverlay<T>(
  BuildContext context, {
  required AppOverlayBuilder<T> builder,
  bool barrierDismissible = true,
}) {
  final overlay = Overlay.of(context, rootOverlay: true);
  final completer = Completer<T?>();
  late final OverlayEntry entry;
  var removed = false;

  void dismiss([T? result]) {
    if (removed) return;
    removed = true;
    entry.remove();
    if (!completer.isCompleted) completer.complete(result);
  }

  entry = OverlayEntry(
    builder: (overlayContext) {
      final host = _AppOverlayHost(
        barrierDismissible: barrierDismissible,
        onBarrierTap: dismiss,
        child: Builder(
          builder: (childContext) => builder(childContext, dismiss),
        ),
      );
      if (Router.maybeOf(overlayContext)?.backButtonDispatcher == null) {
        return host;
      }
      return BackButtonListener(
        onBackButtonPressed: () {
          dismiss();
          return SynchronousFuture<bool>(true);
        },
        child: host,
      );
    },
  );

  overlay.insert(entry);
  return completer.future;
}

class _AppOverlayHost extends StatelessWidget {
  const _AppOverlayHost({
    required this.barrierDismissible,
    required this.onBarrierTap,
    required this.child,
  });

  final bool barrierDismissible;
  final VoidCallback onBarrierTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Positioned.fill(
      child: Material(
        type: MaterialType.transparency,
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: barrierDismissible ? onBarrierTap : null,
                child: ColoredBox(
                  color: c.shadow.withValues(alpha: AppPalette.alphaScrim),
                ),
              ),
            ),
            SafeArea(
              child: Center(
                child: Padding(
                  padding: AppInsets.overlay,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: AppMotion.fast,
                    curve: AppMotion.standardCurve,
                    builder: (context, value, animatedChild) => Opacity(
                      opacity: value,
                      child: Transform.scale(
                        scale:
                            AppMotion.overlayScaleStart +
                            (AppMotion.overlayScaleRange * value),
                        child: animatedChild,
                      ),
                    ),
                    child: child,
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
