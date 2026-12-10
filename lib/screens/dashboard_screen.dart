import 'package:flutter/material.dart';
import '../app_state.dart';
import '../boq/boq_state.dart';
import '../widgets/project_record.dart'; // ProjectRecord
import '../theme/app_theme.dart';
import '../widgets/status_pill.dart';
import 'new_project_screen.dart';
import 'boq_viewer_screen.dart';

/// Dashboard wired to the live API through [AppState].
///
/// Data sources:
///  - Projects:      AppState.fetchProjects()  -> AppState.apiProjects
///  - Rates banner:  AppState.loadRateMaster() -> AppState.rmItems (latest updatedAt)
///
/// Backend project statuses: Planning | Active | On Hold | Completed.
///
/// NOTE: there is no BOQ endpoint in ApiConfig, so the hero card shows
/// real numbers only (project count, total built-up area, status counts).
class DashboardScreen extends StatefulWidget {
  final BoqState boqState;
  final AppState appState;
  const DashboardScreen({super.key, required this.boqState, required this.appState});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String? _filter; // null = All, otherwise a backend status string

  static const _statuses = ['Planning', 'Active', 'On Hold', 'Completed'];
  static const int _staleAfterDays = 30;

  AppState get _s => widget.appState;

  @override
  void initState() {
    super.initState();
    // Post-frame so notifyListeners() inside the fetches never fires mid-build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  Future<void> _load() async {
    await Future.wait([
      _s.fetchProjects(),
      _s.loadRateMaster(), // only used for the "rates last updated" banner
    ]);
  }

  /// Days since the most recently updated rate item. null = no rates yet.
  int? get _ratesDaysAgo {
    DateTime? latest;
    for (final i in _s.rmItems) {
      final d = i.updatedAt;
      if (d != null && (latest == null || d.isAfter(latest))) latest = d;
    }
    return latest == null ? null : DateTime.now().difference(latest.toLocal()).inDays;
  }

  int _count(List<ProjectRecord> all, String status) =>
      all.where((p) => p.status == status).length;

  String get _greeting {
    final h = DateTime.now().hour;
    final g = h < 12 ? 'Good morning' : h < 17 ? 'Good afternoon' : 'Good evening';
    final name = (_s.currentUser?.name ?? '').trim().split(' ').first;
    return name.isEmpty ? g : '$g, $name';
  }

  void _openNewProject() => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => NewProjectScreen(boqState: widget.boqState, appState: widget.appState),
    ),
  ).then((_) {
    if (mounted) _s.fetchProjects(); // refresh after creating
  });

  void _openBoq() => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.navy,
          foregroundColor: Colors.white,
          title: const Text('BOQ Viewer'),
        ),
        body: BoqViewerScreen(boqState: widget.boqState),
      ),
    ),
  );

  void _openRates() {
    // TODO: navigate to your Rate Master screen, e.g. Navigator.pushNamed(context, '/rate-master');
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Open Rate Master from the menu')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _s,
      builder: (context, _) {
        final all = _s.apiProjects;
        final projects = _filter == null ? all : all.where((p) => p.status == _filter).toList();
        final days = _ratesDaysAgo;
        final ratesStale = days == null || days >= _staleAfterDays;
        final planning = _count(all, 'Planning');
        final totalSqft = all.fold<double>(0, (sum, p) => sum + p.builtUpArea.toDouble());

        Widget content;
        if (_s.isLoadingProjects && all.isEmpty) {
          content = ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: const [
              SizedBox(height: 160),
              Center(child: CircularProgressIndicator()),
            ],
          );
        } else if (_s.projectsError != null && all.isEmpty) {
          content = ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              const SizedBox(height: 120),
              const Icon(Icons.cloud_off_outlined, size: 44, color: AppColors.inkFaint),
              const SizedBox(height: 12),
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    _s.projectsError!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.inkMuted),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Center(child: OutlinedButton(onPressed: _load, child: const Text('Retry'))),
            ],
          );
        } else {
          content = ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
            children: [
              // ── Greeting ──────────────────────────────────────────────
              Text(
                _greeting,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.navy),
              ),
              const SizedBox(height: 2),
              Text(
                planning > 0
                    ? '$planning ${planning == 1 ? 'project is' : 'projects are'} in planning'
                    : 'Everything is up to date',
                style: const TextStyle(fontSize: 13.5, color: AppColors.inkMuted),
              ),
              const SizedBox(height: 16),

              // ── Hero ──────────────────────────────────────────────────
              _HeroCard(
                projectCount: all.length,
                totalSqft: totalSqft,
                planning: planning,
                active: _count(all, 'Active'),
                completed: _count(all, 'Completed'),
              ),

              const SizedBox(height: 24),

              // ── Quick actions ─────────────────────────────────────────
              const _SectionTitle('Quick actions'),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _ActionTile(
                      icon: Icons.create_new_folder_outlined,
                      label: 'New project',
                      onTap: _openNewProject,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ActionTile(
                      icon: Icons.description_outlined,
                      label: 'Generate BOQ',
                      onTap: _openBoq,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ActionTile(
                      icon: Icons.currency_rupee_rounded,
                      label: 'Update rates',
                      onTap: _openRates,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // ── Rates status ──────────────────────────────────────────
              _RatesBanner(daysAgo: days, stale: ratesStale, onUpdate: _openRates),

              const SizedBox(height: 24),

              // ── Projects ──────────────────────────────────────────────
              Row(
                children: [
                  const _SectionTitle('Projects'),
                  const Spacer(),
                  Text(
                    _filter == null ? '${all.length} total' : '${projects.length} of ${all.length}',
                    style: const TextStyle(color: AppColors.inkFaint, fontSize: 12.5),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _FilterChip(
                      label: 'All',
                      selected: _filter == null,
                      onTap: () => setState(() => _filter = null),
                    ),
                    ..._statuses.map(
                          (s) => _FilterChip(
                        label: s,
                        selected: _filter == s,
                        onTap: () => setState(() => _filter = s),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (projects.isEmpty)
                _EmptyState(message: all.isEmpty ? 'No projects yet' : 'No projects with this status')
              else
                ...projects.map(
                      (p) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _ProjectCard(project: p, onTap: _openBoq),
                  ),
                ),
            ],
          );
        }

        return Scaffold(
          backgroundColor: Colors.transparent,
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _openNewProject,
            backgroundColor: AppColors.teal,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add),
            label: const Text('New project'),
          ),
          body: RefreshIndicator(onRefresh: _load, child: content),
        );
      },
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════
// Widgets
// ═════════════════════════════════════════════════════════════════════════

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.navy),
  );
}

class _HeroCard extends StatelessWidget {
  final int projectCount;
  final double totalSqft;
  final int planning;
  final int active;
  final int completed;

  const _HeroCard({
    required this.projectCount,
    required this.totalSqft,
    required this.planning,
    required this.active,
    required this.completed,
  });

  String _fmtSqft(double v) {
    final s = v.toStringAsFixed(0);
    return s.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.navy, AppColors.teal],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withOpacity(0.25),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Total projects',
            style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            '$projectCount',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 40,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${_fmtSqft(totalSqft)} sqft built-up',
            style: const TextStyle(color: Colors.white70, fontSize: 12.5),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                _HeroStat(value: '$planning', label: 'Planning', highlight: planning > 0),
                _divider(),
                _HeroStat(value: '$active', label: 'Active'),
                _divider(),
                _HeroStat(value: '$completed', label: 'Completed'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider() => Container(width: 1, height: 28, color: Colors.white24);
}

class _HeroStat extends StatelessWidget {
  final String value;
  final String label;
  final bool highlight;
  const _HeroStat({required this.value, required this.label, this.highlight = false});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: highlight ? AppColors.amberSoft : Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _ActionTile({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      elevation: 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: AppColors.tealSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 22, color: AppColors.teal),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RatesBanner extends StatelessWidget {
  final int? daysAgo; // null = no rates added yet
  final bool stale;
  final VoidCallback onUpdate;
  const _RatesBanner({required this.daysAgo, required this.stale, required this.onUpdate});

  @override
  Widget build(BuildContext context) {
    final fg = stale ? AppColors.amber : AppColors.teal;
    final bg = stale ? AppColors.amberSoft : AppColors.tealSoft;
    final title = daysAgo == null
        ? 'No rates added yet'
        : (stale ? 'Rates are out of date' : 'Rates are up to date');
    final subtitle = daysAgo == null
        ? 'Add rates to generate accurate BOQs'
        : (daysAgo == 0 ? 'Last updated today' : 'Last updated $daysAgo days ago');

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: fg.withOpacity(0.25)),
      ),
      child: Row(
        children: [
          Icon(stale ? Icons.warning_amber_rounded : Icons.check_circle_outline, size: 20, color: fg),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                const SizedBox(height: 2),
                Text(subtitle, style: const TextStyle(color: AppColors.inkMuted, fontSize: 12)),
              ],
            ),
          ),
          TextButton(
            onPressed: onUpdate,
            style: TextButton.styleFrom(foregroundColor: fg),
            child: const Text('Update', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _FilterChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        showCheckmark: false,
        selectedColor: AppColors.navy,
        backgroundColor: Colors.white,
        side: BorderSide(color: selected ? AppColors.navy : AppColors.line),
        labelStyle: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: selected ? Colors.white : AppColors.inkMuted,
        ),
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  final ProjectRecord project;
  final VoidCallback onTap;
  const _ProjectCard({required this.project, required this.onTap});

  ({Color fg, Color bg}) get _statusColors => switch (project.status) {
    'Active' => (fg: AppColors.teal, bg: AppColors.tealSoft),
    'Completed' => (fg: AppColors.green, bg: AppColors.greenSoft),
    'On Hold' => (fg: AppColors.amber, bg: AppColors.amberSoft),
    _ => (fg: AppColors.inkMuted, bg: AppColors.line), // Planning / unknown
  };

  @override
  Widget build(BuildContext context) {
    final colors = _statusColors;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.line),
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Status color strip along the card edge
                Container(
                  width: 5,
                  decoration: BoxDecoration(
                    color: colors.fg,
                    borderRadius: const BorderRadius.horizontal(left: Radius.circular(14)),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                project.projectName,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.navy,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            StatusPill(
                              label: project.status,
                              color: colors.fg,
                              background: colors.bg,
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${project.clientName} · ${project.projectCode}',
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.dataStyle.copyWith(
                            fontSize: 12,
                            color: AppColors.inkFaint,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            const Icon(Icons.location_on_outlined, size: 16, color: AppColors.inkMuted),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                project.siteAddress,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: AppColors.inkMuted, fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _InfoChip(
                              icon: Icons.square_foot_rounded,
                              text: '${project.builtUpArea.toDouble().toStringAsFixed(0)} sqft',
                            ),
                            _InfoChip(
                              icon: Icons.layers_outlined,
                              text: '${project.numberOfFloors} floors',
                            ),
                            _InfoChip(
                              icon: Icons.home_work_outlined,
                              text: project.projectType,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: Center(child: Icon(Icons.chevron_right, color: AppColors.inkFaint)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String text;
  const _InfoChip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.tealSoft,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.teal),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.navy),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String message;
  const _EmptyState({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 32),
      alignment: Alignment.center,
      child: Column(
        children: [
          const Icon(Icons.folder_open_outlined, size: 40, color: AppColors.inkFaint),
          const SizedBox(height: 8),
          Text(
            message,
            style: const TextStyle(color: AppColors.inkMuted, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}