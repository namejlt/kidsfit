import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../domain/models.dart';

IconData activityIcon(String name) => switch (name) {
  'traffic_light' => Icons.traffic_rounded,
  'pets' => Icons.pets_rounded,
  'linear_scale' => Icons.straighten_rounded,
  'sports_volleyball' => Icons.sports_volleyball_rounded,
  'air' => Icons.air_rounded,
  'inbox' => Icons.inbox_rounded,
  'touch_app' => Icons.touch_app_rounded,
  'graphic_eq' => Icons.graphic_eq_rounded,
  'local_shipping' => Icons.local_shipping_rounded,
  'pan_tool' => Icons.pan_tool_rounded,
  'sports_basketball' => Icons.sports_basketball_rounded,
  'swap_horiz' => Icons.swap_horiz_rounded,
  'accessibility_new' => Icons.accessibility_new_rounded,
  'park' => Icons.park_rounded,
  'sports_tennis' => Icons.sports_tennis_rounded,
  'grid_on' => Icons.grid_on_rounded,
  'open_with' => Icons.open_with_rounded,
  'flip' => Icons.flip_rounded,
  'sync_alt' => Icons.sync_alt_rounded,
  'queue_music' => Icons.queue_music_rounded,
  'alt_route' => Icons.alt_route_rounded,
  'sports_gymnastics' => Icons.sports_gymnastics_rounded,
  'directions_walk' => Icons.directions_walk_rounded,
  'balance' => Icons.balance_rounded,
  'swap_calls' => Icons.swap_calls_rounded,
  'child_care' => Icons.child_care_rounded,
  'record_voice_over' => Icons.record_voice_over_rounded,
  'sports_soccer' => Icons.sports_soccer_rounded,
  'family_restroom' => Icons.family_restroom_rounded,
  'restaurant' => Icons.restaurant_rounded,
  _ => Icons.sports_gymnastics_rounded,
};

Color softColorFor(FmsDomain domain) => switch (domain) {
  FmsDomain.movement => kMint,
  FmsDomain.stability => kBlueSoft,
  FmsDomain.control => kPeach,
};

Color strongColorFor(FmsDomain domain) => switch (domain) {
  FmsDomain.movement => kGreen,
  FmsDomain.stability => kSky,
  FmsDomain.control => kOrange,
};

class ActivityBadge extends StatelessWidget {
  const ActivityBadge({
    super.key,
    required this.iconName,
    required this.domain,
    this.size = 54,
  });

  final String iconName;
  final FmsDomain domain;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: softColorFor(domain),
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Icon(
        activityIcon(iconName),
        size: size * 0.52,
        color: strongColorFor(domain),
      ),
    );
  }
}
