import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalCupertinoLocalizations, GlobalMaterialLocalizations;

import 'core/app_theme.dart';
import 'presentation/app_controller.dart';
import 'presentation/home_shell.dart';
import 'presentation/onboarding_screen.dart';
import 'presentation/widgets/common.dart';

class KidsFitApp extends StatelessWidget {
  const KidsFitApp({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '路小动 KidsFit',
      debugShowCheckedModeBanner: false,
      theme: buildKidsFitTheme(),
      locale: const Locale('zh', 'CN'),
      supportedLocales: const [Locale('zh', 'CN')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: ListenableBuilder(
        listenable: controller,
        builder: (context, child) {
          if (!controller.ready) return const _SplashScreen();
          if (controller.bootstrapError != null && controller.child == null) {
            return _BootstrapError(controller: controller);
          }
          if (controller.needsOnboarding || controller.child == null) {
            return OnboardingScreen(controller: controller);
          }
          if (controller.band == null) {
            return _AgeOutsideScreen(controller: controller);
          }
          return HomeShell(controller: controller);
        },
      ),
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('🌱', style: TextStyle(fontSize: 64)),
            SizedBox(height: 12),
            Text(
              '路小动',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: kGreen,
              ),
            ),
            SizedBox(height: 6),
            Text('每天动一动，慢慢就更稳', style: TextStyle(color: Color(0xFF65756E))),
          ],
        ),
      ),
    );
  }
}

class _BootstrapError extends StatelessWidget {
  const _BootstrapError({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: AppCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('🧰', style: TextStyle(fontSize: 48)),
                  const SizedBox(height: 12),
                  Text(
                    '本地档案需要再试一次',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    controller.bootstrapError ?? '未知错误',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: () => controller.initialize(),
                    child: const Text('重新读取本地档案'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AgeOutsideScreen extends StatelessWidget {
  const _AgeOutsideScreen({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final child = controller.child!;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: AppCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('🌿', style: TextStyle(fontSize: 48)),
                  const SizedBox(height: 12),
                  Text(
                    '${child.nickname}，这里仍保留你的成长足迹',
                    style: Theme.of(context).textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    '当前版玩法和推荐按 3–12 岁设计。档案年龄超出范围后不再生成新的运动计划，但原有记录、报告和导出仍然保留。\n如需更换到新年龄段的玩法，请咨询体育教师或儿科/康复专业人员；本应用不替代专业评估。',
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () async {
                      try {
                        final file = await controller.exportSnapshot();
                        if (context.mounted) {
                          showMessage(context, '档案已导出到：${file.path}');
                        }
                      } catch (error) {
                        if (context.mounted) showMessage(context, '$error');
                      }
                    },
                    icon: const Icon(Icons.download_rounded),
                    label: const Text('导出本地档案'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () async {
                      final yes = await askConfirm(
                        context,
                        title: '删除这份本地档案？',
                        message:
                            '将同时删除此儿童的运动记录、户外记录、就诊记录与附件。删除后无法恢复，请先导出需要的记录。',
                        confirmLabel: '确认删除',
                        destructive: true,
                      );
                      if (yes) {
                        try {
                          await controller.deleteCurrentChild();
                        } catch (error) {
                          if (context.mounted) showMessage(context, '$error');
                        }
                      }
                    },
                    child: const Text('删除本地档案'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
