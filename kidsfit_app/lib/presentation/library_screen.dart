import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../domain/activity.dart';
import '../domain/models.dart';
import 'app_controller.dart';
import 'session_screen.dart';
import 'widgets/activity_visuals.dart';
import 'widgets/common.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  FmsDomain? _domain;
  bool _myAgeOnly = true;
  bool _canSoloOnly = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final band = controller.band;
    final activities = controller.catalog.activities
        .where((activity) {
          if (_myAgeOnly && activity.ageBand != band) return false;
          if (_domain != null && activity.primaryFms != _domain) return false;
          if (_canSoloOnly && !activity.canSolo) return false;
          final query = _query.trim().toLowerCase();
          if (query.isNotEmpty) {
            final haystack = [
              activity.title,
              activity.primaryCoordination,
              ...activity.secondaryCoordination,
              ...activity.fmsTags.map((tag) => tag.label),
              ...activity.equipment,
              activity.howToPlay,
            ].join(' ').toLowerCase();
            if (!haystack.contains(query)) return false;
          }
          return true;
        })
        .toList(growable: false);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('玩法百宝箱', style: Theme.of(context).textTheme.headlineLarge),
                const SizedBox(height: 4),
                Text(
                  '挑一个今天想试的。没有“必须做”的项目，也不需要一次做完。',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: const Color(0xFF65756E),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: '搜一搜：单脚站、抛接、爬行……',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: '清空搜索',
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilterChip(
                      label: Text('我家年龄 ${band?.label ?? ''}'),
                      selected: _myAgeOnly,
                      onSelected: (value) => setState(() => _myAgeOnly = value),
                    ),
                    FilterChip(
                      label: const Text('可以自己试试'),
                      selected: _canSoloOnly,
                      onSelected: (value) =>
                          setState(() => _canSoloOnly = value),
                    ),
                    ChoiceChip(
                      label: const Text('全部协调'),
                      selected: _domain == null,
                      onSelected: (_) => setState(() => _domain = null),
                    ),
                    for (final domain in FmsDomain.values)
                      ChoiceChip(
                        label: Text(domain.label),
                        selected: _domain == domain,
                        onSelected: (_) => setState(() => _domain = domain),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '找到 ${activities.length} 个玩法',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    if (_myAgeOnly && band != null)
                      Flexible(
                        child: Text(
                          '想跨年龄看一看，可以关掉“我家年龄”。',
                          textAlign: TextAlign.end,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                if (activities.isEmpty)
                  EmptyHint(
                    icon: Icons.travel_explore_rounded,
                    title: '暂时没有找到这个组合',
                    message: '试试清空搜索，或放宽年龄、协调领域和独立完成的条件。',
                    action: OutlinedButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _query = '';
                          _domain = null;
                          _canSoloOnly = false;
                        });
                      },
                      child: const Text('清空搜索与筛选'),
                    ),
                  )
                else
                  for (final activity in activities)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _LibraryCard(
                        activity: activity,
                        currentBand: band,
                        onTap: () => _openPreview(activity),
                      ),
                    ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _openPreview(Activity activity) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SessionScreen(
          controller: widget.controller,
          activity: activity,
          previewOnly: true,
          childSelected: true,
        ),
      ),
    );
  }
}

class _LibraryCard extends StatelessWidget {
  const _LibraryCard({
    required this.activity,
    required this.currentBand,
    required this.onTap,
  });

  final Activity activity;
  final AgeBand? currentBand;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final otherAge = activity.ageBand != currentBand;
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: AppCard(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ActivityBadge(
              iconName: activity.icon,
              domain: activity.primaryFms,
              size: 52,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          activity.title,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: Color(0xFF8A9892),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${activity.primaryCoordination} · 约 ${activity.estimatedMinutes} 分钟 · ${activity.ageBand.label}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 9),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      TagPill(
                        activity.primaryFms.label,
                        color: softColorFor(activity.primaryFms),
                      ),
                      TagPill(
                        activity.canSolo ? '可以自己试试' : '需要成人协助',
                        color: activity.canSolo
                            ? kMint
                            : const Color(0xFFFFE7D6),
                        icon: activity.canSolo
                            ? Icons.directions_run_rounded
                            : Icons.family_restroom_rounded,
                      ),
                      if (otherAge)
                        const TagPill('跨年龄玩法，可先看看', color: Color(0xFFF2EEF8)),
                      if (activity.evidenceLabel.contains('经验性'))
                        const TagPill('经验性设计', color: Color(0xFFF6EFE6)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    activity.howToPlay,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
