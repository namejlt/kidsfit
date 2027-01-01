import 'package:material_ui/material_ui.dart';

import '../../services/sound_service.dart';
import '../app_controller.dart';

/// One-tap, device-level sound preference. It is separate from child data and
/// stays usable without unlocking the parent area.
class SoundToggle extends StatelessWidget {
  const SoundToggle({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final enabled = controller.soundEnabled;
        return IconButton(
          key: const ValueKey('sound-toggle'),
          tooltip: enabled ? '关闭音效' : '开启音效',
          onPressed: () async {
            final next = !controller.soundEnabled;
            try {
              await controller.setSoundEnabled(next);
              if (next) await controller.playSound(SoundCue.step);
            } catch (_) {
              // The visual state stays unchanged when local persistence fails.
            }
          },
          icon: Icon(
            enabled ? Icons.volume_up_rounded : Icons.volume_off_rounded,
          ),
        );
      },
    );
  }
}
