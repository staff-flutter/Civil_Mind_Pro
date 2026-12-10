import 'package:flutter/material.dart';
import 'compliance_state.dart';
import 'compliance_ui.dart';

// ---------------------------------------------------------------------------
// One row of data per project. Build it from a ComplianceState today, or from
// an API summary response later. The screen only knows this class.
// ---------------------------------------------------------------------------

enum ProjectPhase { notStarted, inProgress, completed }

class ProjectSummary {
  final String id;
  final String name;
  final int gatesApproved;
  final int gatesTotal;
  final bool sourceVerified;
  final int openControls;
  final int openStopWork;
  final int reReview;
  final int lotsReleased;
  final int lotsTotal;
  final int formsResolved;
  final int formsTotal;
  final int evidenceCount;
  final int coreFieldsFilled;
  final int coreFieldsTotal;
  final String? currentGateCode;
  final String? currentGateTitle;

  const ProjectSummary({
    required this.id,
    required this.name,
    required this.gatesApproved,
    required this.gatesTotal,
    required this.sourceVerified,
    this.openControls = 0,
    this.openStopWork = 0,
    this.reReview = 0,
    this.lotsReleased = 0,
    this.lotsTotal = 0,
    this.formsResolved = 0,
    this.formsTotal = 0,
    this.evidenceCount = 0,
    this.coreFieldsFilled = 0,
    this.coreFieldsTotal = 7,
    this.currentGateCode,
    this.currentGateTitle,
  });

  factory ProjectSummary.fromState(String id, ComplianceState s) {
    final n = s.project.name.trim();
    final gate = s.currentRequiredGate;
    return ProjectSummary(
      id: id,
      name: n.isEmpty ? 'Untitled project' : n,
      gatesApproved: s.approvedGateCount,
      gatesTotal: s.totalGateCount,
      sourceVerified: s.sourceSetVerified,
      openControls: s.openControls.length,
      openStopWork: s.openStopWork,
      reReview: s.reReviewCount,
      lotsReleased: s.releasedLotCount,
      lotsTotal: s.lots.length,
      formsResolved: s.resolvedFormCount,
      formsTotal: s.forms.length,
      evidenceCount: s.evidence.length,
      coreFieldsFilled: s.project.coreFieldsFilled,
      coreFieldsTotal: ProjectRecord.coreFieldCount,
      currentGateCode: gate?.code,
      currentGateTitle: gate?.title,
    );
  }

  int get gatesPending => gatesTotal - gatesApproved;
  double get completion => gatesTotal == 0 ? 0 : gatesApproved / gatesTotal;

  ProjectPhase get phase {
    if (gatesTotal > 0 && gatesApproved == gatesTotal) return ProjectPhase.completed;
    if (gatesApproved > 0) return ProjectPhase.inProgress;
    return ProjectPhase.notStarted;
  }
}

// ---------------------------------------------------------------------------
// Prototype helper: listens to every project's state and rebuilds on change.
// ---------------------------------------------------------------------------

class CompliancePortfolioLive extends StatelessWidget {
  final Map<String, ComplianceState> states;
  final void Function(String projectId)? onOpenProject;

  const CompliancePortfolioLive({super.key, required this.states, this.onOpenProject});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge(states.values.toList()),
      builder: (context, _) => CompliancePortfolioScreen(
        projects: [
          for (final e in states.entries) ProjectSummary.fromState(e.key, e.value),
        ],
        onOpenProject: onOpenProject == null ? null : (p) => onOpenProject!(p.id),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Screen
// ---------------------------------------------------------------------------

const _green = Color(0xFF1B7F5C);
const _amber = Color(0xFFB7791F);

class CompliancePortfolioScreen extends StatefulWidget {
  final List<ProjectSummary> projects;
  final void Function(ProjectSummary project)? onOpenProject;
  final Future<void> Function()? onRefresh;

  const CompliancePortfolioScreen({
    super.key,
    required this.projects,
    this.onOpenProject,
    this.onRefresh,
  });

  @override
  State<CompliancePortfolioScreen> createState() => _CompliancePortfolioScreenState();
}

class _CompliancePortfolioScreenState extends State<CompliancePortfolioScreen> {
  ProjectPhase? _filter; // null = all projects

  int _sum(int Function(ProjectSummary p) f) =>
      widget.projects.fold<int>(0, (a, p) => a + f(p));

  @override
  Widget build(BuildContext context) {
    final all = widget.projects;

    // Totals across every project: same figures as the single-project dashboard.
    final gatesDone = _sum((p) => p.gatesApproved);
    final gatesTotal = _sum((p) => p.gatesTotal);
    final verified = all.where((p) => p.sourceVerified).length;
    final blocked = all.length - verified;
    final openControls = _sum((p) => p.openControls);
    final stopWork = _sum((p) => p.openStopWork);
    final reReview = _sum((p) => p.reReview);
    final lotsDone = _sum((p) => p.lotsReleased);
    final lotsAll = _sum((p) => p.lotsTotal);
    final formsDone = _sum((p) => p.formsResolved);
    final formsAll = _sum((p) => p.formsTotal);
    final evidence = _sum((p) => p.evidenceCount);
    final coreDone = _sum((p) => p.coreFieldsFilled);
    final coreAll = _sum((p) => p.coreFieldsTotal);
    final completion = gatesTotal == 0 ? 0.0 : gatesDone / gatesTotal;

    final completed = all.where((p) => p.phase == ProjectPhase.completed).length;
    final inProgress = all.where((p) => p.phase == ProjectPhase.inProgress).length;
    final notStarted = all.where((p) => p.phase == ProjectPhase.notStarted).length;

    final visible = _filter == null ? all : all.where((p) => p.phase == _filter).toList();

    final body = SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Compliance Dashboard · ${all.length} project${all.length == 1 ? '' : 's'}',
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w700, color: CmColors.text)),
              const SizedBox(height: 14),

              // Same six tiles as the project dashboard, summed over all projects.
              _grid(minWide: 3, tiles: [
                _Tile('LIFECYCLE GATES', '$gatesDone/$gatesTotal',
                    '${gatesTotal - gatesDone} pending across all projects'),
                _Tile(
                  'LEGAL SOURCE SET',
                  blocked == 0 ? 'VERIFIED' : '$blocked BLOCKED',
                  '$verified of ${all.length} projects verified',
                  big: false,
                  danger: blocked > 0,
                ),
                _Tile('OPEN CONTROLS', '$openControls',
                    openControls == 0 ? 'No open controls' : 'Blocking review required'),
                _Tile('INSPECTION LOTS', '$lotsDone/$lotsAll', 'Released / total'),
                _Tile('STATUTORY FORMS', '$formsDone/$formsAll', 'Complete or professionally N/A'),
                _Tile('EVIDENCE OBJECTS', '$evidence', 'SHA-256 metadata records'),
              ]),
              const SizedBox(height: 16),

              CmCard(
                title: 'Compliance Readiness',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (blocked > 0)
                      CmBanner(
                        title: 'HARD STOP — legal source set not verified',
                        message: '$blocked project(s) have an unverified legal/source register. '
                            'Gate approvals are blocked on those projects until it is verified.',
                        tone: CmTone.warn,
                      )
                    else if (reReview > 0)
                      CmBanner(
                        title: 'RE-REVIEW REQUIRED',
                        message: '$reReview approved gate(s) were invalidated by a later change '
                            'and must be re-signed.',
                        tone: CmTone.warn,
                      )
                    else
                      const CmBanner(
                        title: 'Source sets verified',
                        message: 'Every project has a verified legal source set.',
                        tone: CmTone.ok,
                      ),
                    const SizedBox(height: 14),
                    _readinessStrip([
                      ['${(completion * 100).round()}%', 'GATE COMPLETION'],
                      ['$stopWork', 'OPEN STOP-WORK'],
                      ['$reReview', 'RE-REVIEW GATES'],
                      ['$coreDone/$coreAll', 'CORE PROJECT FIELDS'],
                    ]),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 18,
                      runSpacing: 6,
                      children: [
                        _legend('Completed', completed, _green),
                        _legend('In progress', inProgress, _amber),
                        _legend('Not started', notStarted, CmColors.muted),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              CmCard(
                title: 'Projects',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _chip('All', all.length, null),
                        _chip('Completed', completed, ProjectPhase.completed),
                        _chip('In progress', inProgress, ProjectPhase.inProgress),
                        _chip('Not started', notStarted, ProjectPhase.notStarted),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (visible.isEmpty)
                      const CmEmpty(
                        title: 'No projects here',
                        subtitle: 'Nothing matches this filter.',
                      )
                    else
                      for (final p in visible) _projectRow(p),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return widget.onRefresh == null
        ? body
        : RefreshIndicator(onRefresh: widget.onRefresh!, child: body);
  }

  // --- layout helpers ---------------------------------------------------------

  Widget _grid({required List<Widget> tiles, int minWide = 3}) {
    return LayoutBuilder(builder: (context, c) {
      final columns = c.maxWidth > 1080 ? 6 : (c.maxWidth > 820 ? minWide : 2);
      const gap = 12.0;
      final w = (c.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: tiles.map((t) => SizedBox(width: w, child: t)).toList(),
      );
    });
  }

  Widget _readinessStrip(List<List<String>> items) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
      decoration: BoxDecoration(color: CmColors.navy, borderRadius: BorderRadius.circular(6)),
      child: Wrap(
        alignment: WrapAlignment.spaceEvenly,
        runSpacing: 16,
        spacing: 16,
        children: items
            .map((i) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(i[0],
                style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'monospace',
                    color: Colors.white)),
            const SizedBox(height: 6),
            Text(i[1],
                style: const TextStyle(
                    fontSize: 10, letterSpacing: 0.7, color: Color(0xFFA8BDD3))),
          ],
        ))
            .toList(),
      ),
    );
  }

  Widget _legend(String label, int count, Color color) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(width: 9, height: 9, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 6),
      Text('$label: $count', style: const TextStyle(fontSize: 12, color: CmColors.text)),
    ],
  );

  Widget _chip(String label, int count, ProjectPhase? value) => ChoiceChip(
    label: Text('$label ($count)'),
    selected: _filter == value,
    onSelected: (_) => setState(() => _filter = value),
  );

  // --- one project card --------------------------------------------------------

  Widget _projectRow(ProjectSummary p) {
    final (label, color) = switch (p.phase) {
      ProjectPhase.completed => ('COMPLETED', _green),
      ProjectPhase.inProgress => ('IN PROGRESS', _amber),
      ProjectPhase.notStarted => ('NOT STARTED', CmColors.muted),
    };

    return InkWell(
      onTap: widget.onOpenProject == null ? null : () => widget.onOpenProject!(p),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          border: Border.all(color: CmColors.border),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(p.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w700, color: CmColors.text)),
                ),
                const SizedBox(width: 8),
                Text(label,
                    style: TextStyle(
                        fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.5, color: color)),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: p.completion,
                minHeight: 7,
                backgroundColor: CmColors.border,
                valueColor: AlwaysStoppedAnimation(
                    p.phase == ProjectPhase.completed ? _green : CmColors.navy),
              ),
            ),
            const SizedBox(height: 6),
            Text('${p.gatesApproved} done · ${p.gatesPending} pending of ${p.gatesTotal} gates',
                style: const TextStyle(fontSize: 12, color: CmColors.muted)),
            const SizedBox(height: 12),
            LayoutBuilder(builder: (context, c) {
              final columns = c.maxWidth > 700 ? 6 : 3;
              const gap = 10.0;
              final w = (c.maxWidth - gap * (columns - 1)) / columns;
              Widget cell(String l, String v, {bool danger = false}) => SizedBox(
                width: w,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l,
                        style: const TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5,
                            color: CmColors.muted)),
                    const SizedBox(height: 3),
                    Text(v,
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: danger ? CmColors.dangerFg : CmColors.navy)),
                  ],
                ),
              );
              return Wrap(
                spacing: gap,
                runSpacing: 12,
                children: [
                  cell('GATES', '${p.gatesApproved}/${p.gatesTotal}'),
                  cell('SOURCE SET', p.sourceVerified ? 'VERIFIED' : 'BLOCKED',
                      danger: !p.sourceVerified),
                  cell('OPEN CONTROLS', '${p.openControls}', danger: p.openStopWork > 0),
                  cell('LOTS', '${p.lotsReleased}/${p.lotsTotal}'),
                  cell('FORMS', '${p.formsResolved}/${p.formsTotal}'),
                  cell('EVIDENCE', '${p.evidenceCount}'),
                ],
              );
            }),
            if (p.currentGateCode != null) ...[
              const SizedBox(height: 10),
              Text('Next: ${p.currentGateCode} · ${p.currentGateTitle}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11.5, color: CmColors.muted)),
            ],
            if (p.openStopWork > 0 || p.reReview > 0) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (p.openStopWork > 0)
                    CmBadge('${p.openStopWork} STOP-WORK', tone: CmTone.danger),
                  if (p.reReview > 0) CmBadge('${p.reReview} RE-REVIEW', tone: CmTone.warn),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final String label;
  final String value;
  final String caption;
  final bool big;
  final bool danger;

  const _Tile(this.label, this.value, this.caption, {this.big = true, this.danger = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: CmColors.card,
        border: Border.all(color: CmColors.border),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.6,
                  color: CmColors.muted)),
          const SizedBox(height: 10),
          Text(value,
              style: TextStyle(
                  fontSize: big ? 24 : 19,
                  fontWeight: FontWeight.bold,
                  color: danger ? CmColors.dangerFg : CmColors.navy)),
          const SizedBox(height: 8),
          Text(caption,
              style: const TextStyle(fontSize: 10.5, color: CmColors.muted, height: 1.35)),
        ],
      ),
    );
  }
}