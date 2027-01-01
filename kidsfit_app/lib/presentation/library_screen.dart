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
  String? _categoryId;
  bool _myAgeOnly = true;
  bool _canSoloOnly = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  int get _extraFilterCount =>
      (_canSoloOnly ? 1 : 0) +
      (_categoryId != null ? 1 : 0) +
      (_myAgeOnly ? 0 : 1);

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final band = controller.band;
    final activeFilters = _extraFilterCount;
    final activities = controller.catalog.activities
        .where((activity) {
          if (_myAgeOnly && activity.ageBand != band) return false;
          if (_categoryId != null && activity.categoryId != _categoryId) {
            return false;
          }
          if (_canSoloOnly && !activity.canSolo) return false;
          final query = _query.trim().toLowerCase();
          if (query.isNotEmpty) {
            final haystack = [
              activity.title,
              activity.categoryLabel,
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
                  '按年龄和今天想练的动作来找。想动时来挑一个，不需要一次做完。',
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
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '找到 ${activities.length} 个玩法',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    OutlinedButton.icon(
                      key: const ValueKey('library-filter'),
                      onPressed: _openFilters,
                      icon: const Icon(Icons.tune_rounded, size: 19),
                      label: Text(
                        activeFilters == 0 ? '筛选' : '筛选 · $activeFilters',
                      ),
                    ),
                  ],
                ),
                if (_categoryId != null) ...[
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: InputChip(
                      avatar: Icon(
                        Icons.category_rounded,
                        size: 18,
                        color: kGreen,
                      ),
                      label: Text(
                        controller.catalog.category(_categoryId!).label,
                      ),
                      onDeleted: () => setState(() => _categoryId = null),
                      deleteButtonTooltipMessage: '关闭此分类',
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                if (activities.isEmpty)
                  EmptyHint(
                    icon: Icons.travel_explore_rounded,
                    title: '暂时没有找到这个组合',
                    message: '换个关键词，或调整筛选条件再看看。',
                    action: OutlinedButton(
                      onPressed: _clearAll,
                      child: const Text('清空搜索与筛选'),
                    ),
                  )
                else
                  for (final activity in activities)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _LibraryCard(
                        activity: activity,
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

  void _clearAll() {
    _searchController.clear();
    setState(() {
      _query = '';
      _categoryId = null;
      _canSoloOnly = false;
      _myAgeOnly = true;
    });
  }

  Future<void> _openFilters() async {
    final result = await showModalBottomSheet<_LibraryFilters>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _FilterSheet(
        catalog: widget.controller.catalog,
        band: widget.controller.band,
        initial: _LibraryFilters(
          categoryId: _categoryId,
          myAgeOnly: _myAgeOnly,
          canSoloOnly: _canSoloOnly,
        ),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _categoryId = result.categoryId;
      _myAgeOnly = result.myAgeOnly;
      _canSoloOnly = result.canSoloOnly;
    });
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

class _LibraryFilters {
  const _LibraryFilters({
    required this.categoryId,
    required this.myAgeOnly,
    required this.canSoloOnly,
  });

  final String? categoryId;
  final bool myAgeOnly;
  final bool canSoloOnly;
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({
    required this.catalog,
    required this.band,
    required this.initial,
  });

  final ActivityCatalog catalog;
  final AgeBand? band;
  final _LibraryFilters initial;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late String? _categoryId = widget.initial.categoryId;
  late bool _myAgeOnly = widget.initial.myAgeOnly;
  late bool _canSoloOnly = widget.initial.canSoloOnly;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          20 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '筛选玩法',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: '关闭筛选',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const _SheetLabel('年龄'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  key: const ValueKey('filter-my-age'),
                  label: Text('我家年龄 ${widget.band?.label ?? ''}'),
                  selected: _myAgeOnly,
                  onSelected: (_) => setState(() => _myAgeOnly = true),
                ),
                ChoiceChip(
                  key: const ValueKey('filter-all-ages'),
                  label: const Text('全部年龄'),
                  selected: !_myAgeOnly,
                  onSelected: (_) => setState(() => _myAgeOnly = false),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const _SheetLabel('运动类别'),
            const SizedBox(height: 4),
            const Text('选一个今天最想试的方向。'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  key: const ValueKey('filter-all-categories'),
                  label: const Text('全部类别'),
                  selected: _categoryId == null,
                  onSelected: (_) => setState(() => _categoryId = null),
                ),
                for (final category in widget.catalog.categories)
                  ChoiceChip(
                    key: ValueKey('filter-category-${category.id}'),
                    label: Text(category.label),
                    selected: _categoryId == category.id,
                    onSelected: (_) =>
                        setState(() => _categoryId = category.id),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            FilterChip(
              key: const ValueKey('filter-solo'),
              label: const Text('只显示可以自己完成的玩法'),
              selected: _canSoloOnly,
              onSelected: (value) => setState(() => _canSoloOnly = value),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                TextButton(
                  onPressed: () => setState(() {
                    _categoryId = null;
                    _myAgeOnly = true;
                    _canSoloOnly = false;
                  }),
                  child: const Text('重置'),
                ),
                const Spacer(),
                FilledButton(
                  key: const ValueKey('filter-apply'),
                  onPressed: () => Navigator.of(context).pop(
                    _LibraryFilters(
                      categoryId: _categoryId,
                      myAgeOnly: _myAgeOnly,
                      canSoloOnly: _canSoloOnly,
                    ),
                  ),
                  child: const Text('应用筛选'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetLabel extends StatelessWidget {
  const _SheetLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) =>
      Text(label, style: Theme.of(context).textTheme.titleMedium);
}

class _LibraryCard extends StatelessWidget {
  const _LibraryCard({required this.activity, required this.onTap});

  final Activity activity;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: AppCard(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            ActivityBadge(
              iconName: activity.icon,
              domain: activity.primaryFms,
              size: 48,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    activity.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${activity.categoryLabel} · ${activity.ageBand.label} · 约 ${activity.estimatedMinutes} 分钟',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (!activity.canSolo) ...[
                    const SizedBox(height: 4),
                    const Text(
                      '需要成人协助',
                      style: TextStyle(
                        color: Color(0xFF9A5B26),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFF8A9892)),
          ],
        ),
      ),
    );
  }
}
