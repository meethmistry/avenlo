import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:avenlo/features/calculators/presentation/pages/calculators_page.dart';
import 'package:avenlo/features/insights/presentation/pages/insights_page.dart';
import 'package:avenlo/features/overview/presentation/pages/overview_page.dart';
import 'package:avenlo/features/transactions/presentation/pages/transactions_page.dart';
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
  static const _pages = <Widget>[
    KeepAlivePage(child: OverviewPage()),
    KeepAlivePage(child: TransactionsPage()),
    KeepAlivePage(child: InsightsPage()),
    KeepAlivePage(child: CalculatorsPage()),
  ];

  final _controller = PageController();
  int _index = 0;

  /// > 0 while a tap-triggered page move is running. Swipe callbacks are
  /// ignored during that time so they can't fight with the tap.
  int _moving = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Bottom bar tap.
  Future<void> _onTabTap(int i) async {
    if (i == _index) return;
    final distance = (i - _index).abs();
    setState(() => _index = i);

    _moving++;
    if (distance == 1) {
      await _controller.animateToPage(
        i,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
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
      // Back on any other tab returns to Home first, then exits the app.
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onTabTap(0);
      },
      child: Scaffold(
        extendBody: true,
        body: PageView(
          controller: _controller,
          onPageChanged: _onPageChanged,
          children: _pages,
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
