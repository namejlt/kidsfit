import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import 'app_controller.dart';
import 'family_screen.dart';
import 'library_screen.dart';
import 'parent_gate.dart';
import 'report_screen.dart';
import 'today_screen.dart';
import 'widgets/common.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.controller});

  final AppController controller;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  Future<void> _selectDestination(int index) async {
    final controller = widget.controller;
    final parentTab = index == 2 || index == 3;
    if (parentTab && !controller.parentUnlocked) {
      final unlocked = await ensureParentUnlocked(context, controller);
      if (!unlocked || !mounted) return;
    }
    if (!parentTab && controller.parentUnlocked) {
      // A child tab should not inherit an unlocked parent session.
      controller.lockParent(notify: false);
    }
    if (mounted) setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final parentTab = _index == 2 || _index == 3;
    final Widget body;
    if (parentTab && !controller.parentUnlocked) {
      body = _ParentLockedView(onUnlock: () => _selectDestination(_index));
    } else if (!controller.hasActiveConsent && !parentTab) {
      body = _ConsentGate(controller: controller);
    } else {
      body = IndexedStack(
        index: _index,
        children: [
          TodayScreen(
            controller: controller,
            onOpenTab: (index) => _selectDestination(index),
          ),
          LibraryScreen(controller: controller),
          ReportScreen(controller: controller),
          FamilyScreen(controller: controller),
        ],
      );
    }
    return Scaffold(
      body: SafeArea(bottom: false, child: body),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        height: 68,
        backgroundColor: Colors.white,
        indicatorColor: kMint,
        onDestinationSelected: _selectDestination,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.today_outlined),
            selectedIcon: Icon(Icons.today_rounded),
            label: '今日',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore_rounded),
            label: '玩法',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights_rounded),
            label: '报告',
          ),
          NavigationDestination(
            icon: Icon(Icons.family_restroom_outlined),
            selectedIcon: Icon(Icons.family_restroom_rounded),
            label: '家人',
          ),
        ],
      ),
    );
  }
}

class _ParentLockedView extends StatelessWidget {
  const _ParentLockedView({required this.onUnlock});

  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: AppCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline_rounded, size: 52, color: kGreen),
                const SizedBox(height: 12),
                Text(
                  '家长页已锁定',
                  style: Theme.of(context).textTheme.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                const Text(
                  '报告、家人设置、备份和删除只对解锁后的监护人显示。请由监护人输入本机 PIN。',
                  textAlign: TextAlign.center,
                  style: TextStyle(height: 1.6),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  key: const ValueKey('unlock-parent'),
                  onPressed: onUnlock,
                  icon: const Icon(Icons.lock_open_rounded),
                  label: const Text('解锁家长页'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ConsentGate extends StatelessWidget {
  const _ConsentGate({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: AppCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('🛡️', style: TextStyle(fontSize: 48)),
                const SizedBox(height: 12),
                Text(
                  '监护人同意已撤回',
                  style: Theme.of(context).textTheme.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                const Text(
                  '已有练习、户外和就诊记录仍安全保存在这台设备上，不会被删除，也不会再新增自动记录。\n\n如果准备好继续使用，请由监护人重新阅读并同意知情说明。',
                  textAlign: TextAlign.center,
                  style: TextStyle(height: 1.6),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () async {
                    try {
                      await controller.acceptConsent();
                    } catch (error) {
                      if (context.mounted) showMessage(context, '$error');
                    }
                  },
                  child: const Text('我已重新阅读并同意，继续使用'),
                ),
                const SizedBox(height: 8),
                const Text(
                  '重新同意也会记录版本与时间，便于以后核对。练习前仍请确认场地与孩子的状态。',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Color(0xFF65756E)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
