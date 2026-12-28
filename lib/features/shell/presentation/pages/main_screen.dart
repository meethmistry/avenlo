import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:avenlo/core/constants/app_motion.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/widgets/app_dialog.dart';
import 'package:avenlo/features/insights/presentation/pages/insights_page.dart';
import 'package:avenlo/features/overview/presentation/pages/overview_page.dart';
import 'package:avenlo/features/transactions/presentation/pages/transactions_page.dart';
import 'package:avenlo/features/wallets/presentation/pages/wallets_page.dart';
import 'package:avenlo/features/shell/presentation/widgets/app_bottom_nav.dart';

/// Holds the bottom bar and the 4 tab pages.
/// Tabs change by tapping the bar OR by swiping left / right.
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  // Same order as AppNavItems.finance.
  static const _transactionsTabIndex = 1;
  static const _walletTabIndex = 3;
  static const _pageCount = 4;

  final _controller = PageController();
  int _index = 0;

  /// > 0 while a tap-triggered page move is running. Swipe callbacks are
  /// ignored during that time so they can't fight with the tap.
  int _moving = 0;
  bool _exitDialogOpen = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _confirmExit() async {
    if (_exitDialogOpen) return;
    _exitDialogOpen = true;
    try {
      final shouldExit = await showAppDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          final c = dialogContext.colors;
          return PopScope(
            // Back pressed again while this dialog is visible closes the app.
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (didPop) return;
              SystemNavigator.pop();
            },
            child: AppDialog(
              icon: Icons.exit_to_app_rounded,
              iconColor: c.error,
              iconBackground: c.errorBg,
              title: AppStrings.exitAppTitle,
              message: AppStrings.exitAppMessage,
              actions: [
                AppDialogActions.negative(
                  label: AppStrings.no,
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                ),
                AppDialogActions.positive(
                  label: AppStrings.exit,
                  destructive: true,
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                ),
              ],
            ),
          );
        },
      );
      if (shouldExit == true) {
        await SystemNavigator.pop();
      }
    } finally {
      _exitDialogOpen = false;
    }
  }

  /// Bottom bar tap.
  Future<void> _onTabTap(int i) async {
    if (i == _index || i < 0 || i >= _pageCount) return;
    final distance = (i - _index).abs();
    setState(() => _index = i);

    _moving++;
    if (distance == 1) {
      await _controller.animateToPage(
        i,
        duration: AppMotion.pageSwitch,
        curve: AppMotion.standardCurve,
      );
    } else {
      // Far jump: skip the in-between pages instead of flashing past them.
      _controller.jumpToPage(i);
    }
    _moving--;
  }

  /// User swiped to another page.
  void _onPageChanged(int i) {
    if (_moving > 0 || i == _index) return;
    HapticFeedback.selectionClick();
    setState(() => _index = i);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Back on any other tab returns to Home first; back on Home asks for
      // confirmation (press back again to exit).
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_index != 0) {
          _onTabTap(0);
        } else {
          _confirmExit();
        }
      },
      child: Scaffold(
        extendBody: true,
        resizeToAvoidBottomInset: false,
        body: PageView(
          controller: _controller,
          onPageChanged: _onPageChanged,
          children: [
            KeepAlivePage(
              child: OverviewPage(
                onOpenWalletTab: () {
                  _onTabTap(_walletTabIndex);
                },
              ),
            ),
            KeepAlivePage(
              child: TransactionsPage(
                isActive: _index == _transactionsTabIndex,
              ),
            ),
            const KeepAlivePage(child: InsightsPage()),
            KeepAlivePage(
              child: WalletListPage(
                isTab: true,
                isActive: _index == _walletTabIndex,
              ),
            ),
          ],
        ),
        bottomNavigationBar: AppBottomNav(
          items: AppNavItems.finance,
          currentIndex: _index,
          onTap: _onTabTap,
        ),
      ),
    );
  }
}

/// Keeps a tab page alive while it is swiped out of view, so its scroll
/// position and state are not lost.
class KeepAlivePage extends StatefulWidget {
  const KeepAlivePage({super.key, required this.child});

  final Widget child;

  @override
  State<KeepAlivePage> createState() => _KeepAlivePageState();
}

class _KeepAlivePageState extends State<KeepAlivePage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
