import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../app_state.dart';
import '../models/defect_logger_model.dart';
import '../theme/app_theme.dart';
import 'dart:convert';

// ═════════════════════════ Tokens ═════════════════════════
class _C {
  static const navy = AppColors.navy;
  static const teal = AppColors.teal;
  static const green = AppColors.green;
  static const muted = AppColors.inkMuted;
  static const faint = AppColors.inkFaint;
  static const line = AppColors.line;
  static const text = Color(0xFF17233A);
  static const surface2 = Color(0xFFF7F9FC);
  static const red = Color(0xFFC0432B);
  static const redSoft = Color(0xFFFAECEB);
}

BoxDecoration _card() => BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.circular(14),
  border: Border.all(color: _C.line),
);

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
String _fmt(DateTime? d) {
  if (d == null) return '—';
  final l = d.toLocal();
  return '${l.day.toString().padLeft(2, '0')} ${_months[l.month - 1]} ${l.year}';
}

const _stages = ['Foundation', 'Plinth', 'Ground Floor', 'First Floor', 'Plastering', 'Terrace'];
const _severities = ['Critical', 'Major', 'Minor'];

Color _historyColor(String c) => switch (c) {
  'red' => _C.red,
  'green' => _C.green,
  'purple' => const Color(0xFF7A4FD0),
  _ => const Color(0xFFD98A1F),
};

// ═════════════════════════ Screen ═════════════════════════

class DefectLoggerScreen extends StatefulWidget {
  final AppState appState;
  const DefectLoggerScreen({super.key, required this.appState});

  @override
  State<DefectLoggerScreen> createState() => _DefectLoggerScreenState();
}

class _DefectLoggerScreenState extends State<DefectLoggerScreen> {
  AppState get app => widget.appState;

  String? _projectId;
  DefectStatus? _statusTab;
  String _stage = 'All stages';
  String _severity = 'All severities';
  String _query = '';
  bool _overdueOnly = false;
  bool _showBanner = true;
  bool _showDeleted = false;
  bool _busy = false;

  DateTime get _today => DateUtils.dateOnly(DateTime.now());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (app.apiProjects.isEmpty) await app.fetchProjects(query: {'isActive': true, 'limit': 100});
      if (mounted) setState(() {});
    });
  }

  void _snack(String msg, {bool error = false}) {
    final m = ScaffoldMessenger.maybeOf(context);
    m?.hideCurrentSnackBar();
    m?.showSnackBar(SnackBar(content: Text(msg), backgroundColor: error ? Colors.red : Colors.green));
  }

  Future<void> _selectProject(String id) async {
    setState(() {
      _projectId = id;
      _showDeleted = false;
    });
    await Future.wait([app.loadDefects(id), app.loadDeletedDefects(id)]);
  }
  Future<void> _refresh() async {
    // Always refresh the project list so new projects show up in the picker.
    await app.fetchProjects(query: {'isActive': true, 'limit': 100});
    if (_projectId == null) return;
    // silent: true keeps the current list on screen instead of flashing a spinner
    await Future.wait([
      app.loadDefects(_projectId!, silent: true),
      app.loadDeletedDefects(_projectId!),
    ]);
  }
  bool _isOverdue(DefectRecord d) =>
      (d.status == DefectStatus.open || d.status == DefectStatus.inProgress) &&
          d.dueDate != null &&
          DateUtils.dateOnly(d.dueDate!.toLocal()).isBefore(_today);

  int _count(DefectStatus s) => app.defects.where((d) => d.status == s).length;

  List<String> get _stageOptions {
    final fromData = app.defects.map((d) => d.stage).where((s) => s.isNotEmpty);
    return ['All stages', ...{..._stages, ...fromData}];
  }

  List<DefectRecord> get _filtered {
    final q = _query.trim().toLowerCase();
    return app.defects.where((d) {
      if (_statusTab != null && d.status != _statusTab) return false;
      if (_overdueOnly && !_isOverdue(d)) return false;
      if (_stage != 'All stages' && d.stage != _stage) return false;
      if (_severity != 'All severities' && d.severity != _severity) return false;
      if (q.isNotEmpty &&
          !(d.displayId.toLowerCase().contains(q) ||
              d.description.toLowerCase().contains(q) ||
              d.location.toLowerCase().contains(q))) {
        return false;
      }
      return true;
    }).toList();
  }

  bool get _hasFilters =>
      _statusTab != null || _overdueOnly || _stage != 'All stages' || _severity != 'All severities' || _query.isNotEmpty;

  void _clearFilters() => setState(() {
    _statusTab = null;
    _overdueOnly = false;
    _stage = 'All stages';
    _severity = 'All severities';
    _query = '';
  });

  // ───────── actions ─────────

  Future<void> _run(Future<String?> Function() op, String okMsg) async {
    setState(() => _busy = true);
    final err = await op();
    if (!mounted) return;
    setState(() => _busy = false);
    _snack(err ?? okMsg, error: err != null);
  }

  Future<void> _advance(DefectRecord d) =>
      _run(() => app.setDefectStatus(_projectId!, d.id, d.status.next), '${d.displayId} → ${d.status.next.label}');

  Future<void> _addMedia(DefectRecord d, String stage) async {
    final result = await FilePicker.platform.pickFiles(withData: false, allowMultiple: true);
    if (result == null) return;
    final files = [
      for (final f in result.files.take(5))
        if (f.path != null) (path: f.path!, name: f.name),
    ];
    if (files.isEmpty) return;
    if (result.files.length > 5) _snack('Only the first 5 files were uploaded.');
    await _run(() => app.addDefectMedia(_projectId!, d.id, stage, files), 'Photos added ($stage)');
  }

  Future<void> _edit(DefectRecord d) async {
    final body = await showDialog<Map<String, dynamic>>(context: context, builder: (_) => _EditDialog(defect: d));
    if (body == null || !mounted) return;
    await _run(() => app.updateDefectDetails(_projectId!, d.id, body), 'Defect updated');
  }

  Future<bool> _confirm(String title, String body, String action) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text(action),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _delete(DefectRecord d) async {
    if (!await _confirm('Delete defect?', '${d.displayId} moves to Deleted and can be recovered.', 'Delete')) return;
    await _run(() => app.deleteDefect(_projectId!, d.id), '${d.displayId} deleted');
  }

  Future<void> _recover(DefectRecord d) =>
      _run(() => app.recoverDefect(_projectId!, d.id), '${d.displayId} recovered');

  Future<void> _hardDelete(DefectRecord d) async {
    if (!await _confirm('Delete permanently?', '${d.displayId} will be gone for good. This cannot be undone.',
        'Delete forever')) {
      return;
    }
    await _run(() => app.hardDeleteDefect(_projectId!, d.id), '${d.displayId} permanently deleted');
  }

  Future<void> _openRaise() async {
    if (_projectId == null) {
      _snack('Select a project first', error: true);
      return;
    }
    final result = await showModalBottomSheet<_RaiseResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _RaiseSheet(today: _today),
    );
    if (result == null || !mounted) return;
    await _run(() => app.raiseDefect(_projectId!, result.fields, result.files), 'Defect raised');
  }

  void _openDetails(DefectRecord d) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _DetailSheet(
        app: app,
        defectId: d.id,
        isOverdue: _isOverdue,
        onAdvance: _advance,
        onAddMedia: _addMedia,
        onEdit: _edit,
        onDelete: _delete,
      ),
    );
  }

  // ───────── build ─────────

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final list = _showDeleted ? app.deletedDefects : _filtered;
        final active = _count(DefectStatus.open) + _count(DefectStatus.inProgress);
        final criticalActive = app.defects
            .where((d) =>
        d.severity == 'Critical' &&
            (d.status == DefectStatus.open || d.status == DefectStatus.inProgress))
            .length;
        final overdue = app.defects.where(_isOverdue).length;

        return Scaffold(
          backgroundColor: Colors.transparent,
          floatingActionButton: _projectId == null
              ? null
              : FloatingActionButton.extended(
            onPressed: _busy ? null : _openRaise,
            backgroundColor: _C.teal,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Raise defect', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
          body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: RefreshIndicator(
                color: _C.teal,
                onRefresh: _refresh,
                child: CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Defect logger',
                                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: _C.navy)),
                            const SizedBox(height: 2),
                            const Text('Quality enforcement', style: TextStyle(fontSize: 13, color: _C.muted)),
                            const SizedBox(height: 14),
                            _projectPicker(),
                            if (_projectId != null) ...[
                              const SizedBox(height: 16),
                              if (_busy) const Padding(padding: EdgeInsets.only(bottom: 10), child: LinearProgressIndicator()),
                              _Hero(
                                active: active,
                                critical: criticalActive,
                                open: _count(DefectStatus.open),
                                inProgress: _count(DefectStatus.inProgress),
                                rectified: _count(DefectStatus.rectified),
                                closed: _count(DefectStatus.closed),
                              ),
                              if (_showBanner && overdue > 0 && !_showDeleted) ...[
                                const SizedBox(height: 10),
                                _OverdueBanner(
                                  count: overdue,
                                  onShow: () => setState(() {
                                    _clearFilters();
                                    _overdueOnly = true;
                                  }),
                                  onDismiss: () => setState(() => _showBanner = false),
                                ),
                              ],
                              const SizedBox(height: 20),
                              _statusPills(),
                              const SizedBox(height: 14),
                              if (!_showDeleted) _controls(list.length),
                              if (app.defectsError != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(app.defectsError!, style: const TextStyle(color: Colors.red, fontSize: 12)),
                                ),
                              const SizedBox(height: 14),
                            ],
                          ],
                        ),
                      ),
                    ),
                    if (_projectId == null)
                      const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.all(40),
                          child: Center(
                              child: Text('Select a project to see its defects.', style: TextStyle(color: _C.muted))),
                        ),
                      )
                    else if (app.isLoadingDefects)
                      const SliverToBoxAdapter(
                          child: Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator())))
                    else if (list.isEmpty)
                        SliverToBoxAdapter(
                          child: _showDeleted
                              ? const Padding(
                              padding: EdgeInsets.all(40),
                              child: Center(child: Text('No deleted defects.', style: TextStyle(color: _C.muted))))
                              : _EmptyState(
                            message: app.defects.isEmpty ? 'No defects raised yet' : 'No defects match your filters',
                            onClear: _clearFilters,
                            showClear: app.defects.isNotEmpty,
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                          sliver: SliverList.separated(
                            itemCount: list.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 10),
                            itemBuilder: (_, i) => _showDeleted
                                ? _DeletedCard(
                              defect: list[i],
                              onRecover: () => _recover(list[i]),
                              onHardDelete: () => _hardDelete(list[i]),
                            )
                                : _DefectCard(
                              defect: list[i],
                              overdue: _isOverdue(list[i]),
                              daysOverdue: list[i].dueDate == null
                                  ? 0
                                  : _today.difference(DateUtils.dateOnly(list[i].dueDate!.toLocal())).inDays,
                              busy: _busy,
                              onDetails: () => _openDetails(list[i]),
                              onAdvance: () => _advance(list[i]),
                            ),
                          ),
                        ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _projectPicker() {
    final projects = app.apiProjects;
    return DropdownButtonFormField<String>(
      value: projects.any((p) => p.id == _projectId) ? _projectId : null,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Project'),
      items: projects
          .map((p) => DropdownMenuItem(value: p.id, child: Text(p.projectName, overflow: TextOverflow.ellipsis)))
          .toList(),
      onChanged: (v) {
        if (v != null) _selectProject(v);
      },
    );
  }

  Widget _statusPills() {
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: _Chip(
              label: 'All (${app.defects.length})',
              selected: !_showDeleted && _statusTab == null,
              onTap: () => setState(() {
                _showDeleted = false;
                _statusTab = null;
              }),
            ),
          ),
          for (final s in DefectStatus.values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _Chip(
                label: '${s.label} (${_count(s)})',
                selected: !_showDeleted && _statusTab == s,
                onTap: () => setState(() {
                  _showDeleted = false;
                  _statusTab = _statusTab == s ? null : s;
                }),
              ),
            ),
          _Chip(
            label: 'Deleted (${app.deletedDefects.length})',
            selected: _showDeleted,
            onTap: () => setState(() => _showDeleted = !_showDeleted),
          ),
        ],
      ),
    );
  }

  Widget _controls(int shown) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SearchField(
          hint: 'Search by ID, description or location',
          value: _query,
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _Dropdown(value: _stage, options: _stageOptions, onChanged: (v) => setState(() => _stage = v)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _Dropdown(
                value: _severity,
                options: const ['All severities', ..._severities],
                onChanged: (v) => setState(() => _severity = v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Text('Showing $shown of ${app.defects.length} defects',
                style: const TextStyle(fontSize: 12.5, color: _C.muted)),
            if (_overdueOnly) ...[
              const SizedBox(width: 8),
              const _Pill('Overdue only', fg: _C.red, bg: _C.redSoft),
            ],
            const Spacer(),
            if (_hasFilters)
              GestureDetector(
                onTap: _clearFilters,
                child: const Text('Clear filters',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: _C.teal)),
              ),
          ],
        ),
      ],
    );
  }
}

// ═════════════════════════ Hero & banner ═════════════════════════

class _Hero extends StatelessWidget {
  const _Hero({
    required this.active,
    required this.critical,
    required this.open,
    required this.inProgress,
    required this.rectified,
    required this.closed,
  });
  final int active, critical, open, inProgress, rectified, closed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_C.navy, _C.teal],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Quality & compliance status',
              style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('$active',
                  style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w800, height: 1.1)),
              const SizedBox(width: 8),
              const Expanded(
                child: Padding(
                  padding: EdgeInsets.only(bottom: 6),
                  child: Text('active defects need action', style: TextStyle(color: Colors.white70, fontSize: 12.5)),
                ),
              ),
              if (critical > 0)
                Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(color: _C.red, borderRadius: BorderRadius.circular(8)),
                  child: Text('$critical critical',
                      style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w800)),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
            child: Row(
              children: [
                _HeroStat('$open', 'Open'),
                Container(width: 1, height: 28, color: Colors.white24),
                _HeroStat('$inProgress', 'In progress'),
                Container(width: 1, height: 28, color: Colors.white24),
                _HeroStat('$rectified', 'Rectified'),
                Container(width: 1, height: 28, color: Colors.white24),
                _HeroStat('$closed', 'Closed'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat(this.value, this.label);
  final String value, label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
        ],
      ),
    );
  }
}

class _OverdueBanner extends StatelessWidget {
  const _OverdueBanner({required this.count, required this.onShow, required this.onDismiss});
  final int count;
  final VoidCallback onShow, onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 6, 4, 6),
      decoration: BoxDecoration(
        color: _C.redSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _C.red.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          const Icon(Icons.schedule_rounded, size: 20, color: _C.red),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(count == 1 ? '1 defect is overdue' : '$count defects are overdue',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: _C.text)),
                const SizedBox(height: 2),
                const Text('Follow up with the assigned contractors',
                    style: TextStyle(color: _C.muted, fontSize: 12)),
              ],
            ),
          ),
          TextButton(
            onPressed: onShow,
            style: TextButton.styleFrom(foregroundColor: _C.red),
            child: const Text('Show', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 18, color: _C.muted),
            visualDensity: VisualDensity.compact,
            onPressed: onDismiss,
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════ Cards ═════════════════════════

Widget _meta(IconData icon, String text, {Color color = _C.muted}) => Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    Icon(icon, size: 14, color: color),
    const SizedBox(width: 4),
    Flexible(
      child: Text(text,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 11.5, color: color, fontWeight: color == _C.muted ? null : FontWeight.w700)),
    ),
  ],
);

class _DefectCard extends StatelessWidget {
  const _DefectCard({
    required this.defect,
    required this.overdue,
    required this.daysOverdue,
    required this.busy,
    required this.onDetails,
    required this.onAdvance,
  });
  final DefectRecord defect;
  final bool overdue, busy;
  final int daysOverdue;
  final VoidCallback onDetails, onAdvance;

  @override
  Widget build(BuildContext context) {
    final d = defect;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onDetails,
        child: Container(
          decoration: _card(),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 5,
                  decoration: BoxDecoration(
                    color: d.severityColor,
                    borderRadius: const BorderRadius.horizontal(left: Radius.circular(14)),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(d.displayId,
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: _C.navy)),
                            const SizedBox(width: 8),
                            _Pill(d.severity, fg: d.severityColor, bg: d.severityColor.withValues(alpha: 0.12)),
                            const Spacer(),
                            _Pill(d.status.label, fg: d.status.color, bg: d.status.color.withValues(alpha: 0.12)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text([d.stage, d.location].where((s) => s.isNotEmpty).join(' · '),
                            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: _C.navy, height: 1.3)),
                        const SizedBox(height: 4),
                        Text(d.description,
                            style: const TextStyle(fontSize: 12.5, color: _C.muted, height: 1.4),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 14,
                          runSpacing: 6,
                          children: [
                            _meta(Icons.person_outline, d.assignedTo.name),
                            overdue
                                ? _meta(Icons.event_busy_outlined, 'Overdue ${daysOverdue}d', color: _C.red)
                                : _meta(Icons.event_outlined, 'Due ${_fmt(d.dueDate)}'),
                            _meta(Icons.photo_camera_outlined, '${d.photoCount} photos'),
                            if (d.govtCode.isNotEmpty) _meta(Icons.menu_book_outlined, d.govtCode),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: onDetails,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: _C.text,
                                  side: const BorderSide(color: _C.line),
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                                child: const Text('Details', style: TextStyle(fontSize: 12.5)),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: FilledButton(
                                onPressed: busy ? null : onAdvance,
                                style: FilledButton.styleFrom(
                                  backgroundColor: d.status == DefectStatus.rectified ? _C.green : _C.navy,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                                child: Text(d.status.actionLabel,
                                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DeletedCard extends StatelessWidget {
  const _DeletedCard({required this.defect, required this.onRecover, required this.onHardDelete});
  final DefectRecord defect;
  final VoidCallback onRecover, onHardDelete;

  @override
  Widget build(BuildContext context) {
    final d = defect;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(d.displayId, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: _C.muted)),
              const SizedBox(width: 8),
              _Pill(d.severity, fg: d.severityColor, bg: d.severityColor.withValues(alpha: 0.12)),
              const Spacer(),
              const _Pill('Deleted', fg: _C.muted, bg: _C.surface2),
            ],
          ),
          const SizedBox(height: 8),
          Text([d.stage, d.location].where((s) => s.isNotEmpty).join(' · '),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _C.text)),
          const SizedBox(height: 4),
          Text(d.description,
              maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: _C.muted)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onHardDelete,
                  style: OutlinedButton.styleFrom(foregroundColor: _C.red, side: const BorderSide(color: _C.red)),
                  child: const Text('Delete forever', style: TextStyle(fontSize: 12.5)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: onRecover,
                  style: FilledButton.styleFrom(backgroundColor: _C.teal, foregroundColor: Colors.white),
                  child: const Text('Recover', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════ Details sheet ═════════════════════════

class _DetailSheet extends StatelessWidget {
  const _DetailSheet({
    required this.app,
    required this.defectId,
    required this.isOverdue,
    required this.onAdvance,
    required this.onAddMedia,
    required this.onEdit,
    required this.onDelete,
  });
  final AppState app;
  final String defectId;
  final bool Function(DefectRecord) isOverdue;
  final Future<void> Function(DefectRecord) onAdvance, onEdit, onDelete;
  final Future<void> Function(DefectRecord, String) onAddMedia;

  Widget _row(IconData icon, String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: _C.muted),
        const SizedBox(width: 10),
        SizedBox(width: 92, child: Text(label, style: const TextStyle(fontSize: 12.5, color: _C.muted))),
        Expanded(
          child: Text(value,
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: _C.text, height: 1.3)),
        ),
      ],
    ),
  );

  Widget _mediaStrip(BuildContext context, String title, String stage, List<DefectProof> items, DefectRecord d) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('$title (${items.length})',
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: _C.muted)),
            const Spacer(),
            TextButton.icon(
              onPressed: () => onAddMedia(d, stage),
              icon: const Icon(Icons.add_a_photo_outlined, size: 16),
              label: const Text('Add', style: TextStyle(fontSize: 12)),
              style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
            ),
          ],
        ),
        const SizedBox(height: 4),
        if (items.isEmpty)
          const Text('None yet.', style: TextStyle(fontSize: 12, color: _C.faint))
        else
          SizedBox(
            height: 72,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final p = items[i];
                return ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: 72,
                    decoration: BoxDecoration(color: _C.surface2, border: Border.all(color: _C.line)),
                    child: p.isImage
                        ? Image.network(p.url!, fit: BoxFit.cover,
                        errorBuilder: (_, e, __) {
                          debugPrint('Defect image failed "${p.url}": $e');
                          return const Icon(Icons.broken_image_outlined, color: _C.faint);
                        })
                        : Icon(p.type == 'pdf' ? Icons.picture_as_pdf_outlined : Icons.attach_file, color: _C.faint),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        DefectRecord? d;
        for (final x in app.defects) {
          if (x.id == defectId) d = x;
        }
        if (d == null) {
          return const Padding(padding: EdgeInsets.all(40), child: Center(child: Text('Defect no longer available.')));
        }
        final defect = d;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                    width: 40, height: 4, decoration: BoxDecoration(color: _C.line, borderRadius: BorderRadius.circular(2))),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(defect.displayId,
                        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: _C.navy)),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    tooltip: 'Edit details',
                    onPressed: () {
                      Navigator.pop(context);
                      onEdit(defect);
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: _C.red),
                    tooltip: 'Delete',
                    onPressed: () {
                      Navigator.pop(context);
                      onDelete(defect);
                    },
                  ),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _Pill(defect.severity, fg: defect.severityColor, bg: defect.severityColor.withValues(alpha: 0.12)),
                  _Pill(defect.status.label, fg: defect.status.color, bg: defect.status.color.withValues(alpha: 0.12)),
                  if (isOverdue(defect)) const _Pill('Overdue', fg: _C.red, bg: _C.redSoft),
                ],
              ),
              const SizedBox(height: 14),
              Text([defect.stage, defect.location].where((s) => s.isNotEmpty).join(' · '),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _C.navy, height: 1.3)),
              const SizedBox(height: 16),
              _StatusStepper(status: defect.status),
              const SizedBox(height: 18),
              const Text('Description', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: _C.muted)),
              const SizedBox(height: 4),
              Text(defect.description, style: const TextStyle(fontSize: 14, height: 1.5, color: _C.text)),
              const SizedBox(height: 18),
              if (defect.govtCode.isNotEmpty) _row(Icons.menu_book_outlined, 'Code', defect.govtCode),
              _row(Icons.person_outline, 'Assigned to', defect.assignedTo.name),
              _row(Icons.event_outlined, 'Due date', _fmt(defect.dueDate)),
              _row(Icons.flag_outlined, 'Raised on', _fmt(defect.raisedOn)),
              if (defect.closedOn != null) _row(Icons.check_circle_outline, 'Closed on', _fmt(defect.closedOn)),
              const SizedBox(height: 4),
              _mediaStrip(context, 'Before photos', 'before', defect.before, defect),
              const SizedBox(height: 8),
              _mediaStrip(context, 'After photos', 'after', defect.after, defect),
              if (defect.history.isNotEmpty) ...[
                const SizedBox(height: 18),
                const Text('History', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: _C.muted)),
                const SizedBox(height: 8),
                for (final h in defect.history.reversed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(top: 5, right: 10),
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(color: _historyColor(h.color), shape: BoxShape.circle),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(h.action, style: const TextStyle(fontSize: 13, color: _C.text)),
                              Text('${h.by.isEmpty ? '' : '${h.by} · '}${_fmt(h.date)}',
                                  style: const TextStyle(fontSize: 11.5, color: _C.muted)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    Navigator.pop(context);
                    onAdvance(defect);
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: defect.status == DefectStatus.rectified ? _C.green : _C.teal,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(defect.status.actionLabel, style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StatusStepper extends StatelessWidget {
  const _StatusStepper({required this.status});
  final DefectStatus status;

  @override
  Widget build(BuildContext context) {
    const steps = DefectStatus.values;
    final current = status.index;

    Widget dot(int i) {
      final done = i <= current;
      return Column(
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: done ? _C.teal : Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: done ? _C.teal : _C.line, width: 2),
            ),
            child: done && i < current
                ? const Icon(Icons.check, size: 14, color: Colors.white)
                : (i == current ? const Icon(Icons.circle, size: 8, color: Colors.white) : null),
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: 64,
            child: Text(steps[i].label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: i == current ? FontWeight.w800 : FontWeight.w500,
                  color: i == current ? _C.navy : _C.muted,
                )),
          ),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      decoration: BoxDecoration(color: _C.surface2, borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < steps.length; i++) ...[
            dot(i),
            if (i != steps.length - 1)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Container(height: 2, color: i < current ? _C.teal : _C.line),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

// ═════════════════════════ Shared widgets ═════════════════════════

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      selectedColor: _C.navy,
      backgroundColor: Colors.white,
      side: BorderSide(color: selected ? _C.navy : _C.line),
      labelStyle: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: selected ? Colors.white : _C.muted),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.label, {required this.fg, required this.bg});
  final String label;
  final Color fg, bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: fg)),
    );
  }
}

OutlineInputBorder _border(Color c, [double w = 1]) =>
    OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c, width: w));

class _SearchField extends StatefulWidget {
  const _SearchField({required this.hint, required this.value, required this.onChanged});
  final String hint;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  late final TextEditingController _ctl = TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(covariant _SearchField old) {
    super.didUpdateWidget(old);
    if (widget.value != _ctl.text) {
      _ctl.value = TextEditingValue(
          text: widget.value, selection: TextSelection.collapsed(offset: widget.value.length));
    }
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _ctl,
      onChanged: widget.onChanged,
      style: const TextStyle(fontSize: 14),
      decoration: InputDecoration(
        isDense: true,
        hintText: widget.hint,
        hintStyle: const TextStyle(fontSize: 14, color: _C.faint),
        prefixIcon: const Icon(Icons.search, size: 20, color: _C.faint),
        suffixIcon: widget.value.isEmpty
            ? null
            : IconButton(icon: const Icon(Icons.close, size: 18), onPressed: () => widget.onChanged('')),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        border: _border(_C.line),
        enabledBorder: _border(_C.line),
        focusedBorder: _border(_C.teal, 1.5),
      ),
    );
  }
}

class _Dropdown extends StatelessWidget {
  const _Dropdown({required this.value, required this.options, required this.onChanged, this.label});
  final String? label;
  final String value;
  final List<String> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final safe = options.contains(value) ? value : options.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(label!, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: _C.muted)),
          const SizedBox(height: 6),
        ],
        Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: _C.surface2,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _C.line),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: safe,
              isExpanded: true,
              isDense: true,
              icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
              style: const TextStyle(fontSize: 14, color: _C.text),
              items: [
                for (final o in options)
                  DropdownMenuItem<String>(value: o, child: Text(o, overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => v == null ? null : onChanged(v),
            ),
          ),
        ),
      ],
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.controller, this.hint, this.maxLines = 1, this.errorText, this.onChanged});
  final String label;
  final TextEditingController controller;
  final String? hint;
  final int maxLines;
  final String? errorText;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: _C.muted)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          maxLines: maxLines,
          onChanged: onChanged,
          style: const TextStyle(fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(fontSize: 14, color: _C.faint),
            errorText: errorText,
            isDense: true,
            filled: true,
            fillColor: _C.surface2,
            contentPadding: const EdgeInsets.all(12),
            border: _border(_C.line),
            enabledBorder: _border(_C.line),
            focusedBorder: _border(_C.teal, 1.5),
            errorBorder: _border(_C.red),
            focusedErrorBorder: _border(_C.red, 1.5),
          ),
        ),
      ],
    );
  }
}

class _DateButton extends StatelessWidget {
  const _DateButton({required this.date, required this.onTap});
  final DateTime date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: _C.surface2,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _C.line),
        ),
        child: Row(
          children: [
            const Icon(Icons.event_outlined, size: 18, color: _C.muted),
            const SizedBox(width: 10),
            Text(_fmt(date), style: const TextStyle(fontSize: 14, color: _C.text)),
            const Spacer(),
            const Icon(Icons.edit_calendar_outlined, size: 18, color: _C.muted),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.message, required this.onClear, required this.showClear});
  final String message;
  final VoidCallback onClear;
  final bool showClear;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          const Icon(Icons.search_off_rounded, size: 44, color: _C.faint),
          const SizedBox(height: 10),
          Text(message, style: const TextStyle(fontWeight: FontWeight.w700, color: _C.muted)),
          if (showClear) ...[
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onClear, child: const Text('Clear filters')),
          ],
        ],
      ),
    );
  }
}

// ═════════════════════════ Raise defect sheet ═════════════════════════

class _RaiseResult {
  final Map<String, dynamic> fields;
  final List<({String path, String name})> files;
  _RaiseResult(this.fields, this.files);
}

class _RaiseSheet extends StatefulWidget {
  const _RaiseSheet({required this.today});
  final DateTime today;

  @override
  State<_RaiseSheet> createState() => _RaiseSheetState();
}

class _RaiseSheetState extends State<_RaiseSheet> {
  String _stage = _stages[2];
  String _severity = 'Critical';
  late DateTime _due = widget.today.add(const Duration(days: 7));
  final _location = TextEditingController();
  final _desc = TextEditingController();
  final _code = TextEditingController();
  final _assignee = TextEditingController();
  final List<({String path, String name})> _files = [];
  bool _submitted = false;

  @override
  void dispose() {
    for (final c in [_location, _desc, _code, _assignee]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDue() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _due,
      firstDate: widget.today,
      lastDate: widget.today.add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _due = picked);
  }

  Future<void> _pickFiles() async {
    final result = await FilePicker.platform.pickFiles(withData: false, allowMultiple: true);
    if (result == null) return;
    setState(() {
      for (final f in result.files) {
        if (f.path != null && _files.length < 5) _files.add((path: f.path!, name: f.name));
      }
    });
  }

  void _submit() {
    setState(() => _submitted = true);
    if (_location.text.trim().isEmpty || _desc.text.trim().isEmpty || _assignee.text.trim().isEmpty) return;
    Navigator.pop(
      context,
      _RaiseResult({
        'stage': _stage,
        'location': _location.text.trim(),
        'description': _desc.text.trim(),
        if (_code.text.trim().isNotEmpty) 'govtCode': _code.text.trim(),
        'severity': _severity,
        'assignedToName': _assignee.text.trim(),
        'dueDate': _due.toIso8601String(),
      }, _files),
    );
  }

  @override
  Widget build(BuildContext context) {
    String? err(TextEditingController c, String msg) => _submitted && c.text.trim().isEmpty ? msg : null;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                  width: 40, height: 4, decoration: BoxDecoration(color: _C.line, borderRadius: BorderRadius.circular(2))),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Expanded(
                  child: Text('Raise defect',
                      style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: _C.navy)),
                ),
                IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
              ],
            ),
            const SizedBox(height: 8),
            _Dropdown(label: 'Construction stage', value: _stage, options: _stages, onChanged: (v) => setState(() => _stage = v)),
            const SizedBox(height: 14),
            _Field(
              label: 'Location / grid reference',
              controller: _location,
              hint: 'e.g. Column C3 — North side',
              errorText: err(_location, 'Enter the location'),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 14),
            _Dropdown(label: 'Severity', value: _severity, options: _severities, onChanged: (v) => setState(() => _severity = v)),
            const SizedBox(height: 14),
            _Field(
              label: 'What is wrong?',
              controller: _desc,
              hint: 'Describe the quality issue you found',
              maxLines: 3,
              errorText: err(_desc, 'Add a short description'),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 14),
            _Field(label: 'Code reference (optional)', controller: _code, hint: 'e.g. IS 456:2000 Cl.26.4.1'),
            const SizedBox(height: 14),
            _Field(
              label: 'Assign to',
              controller: _assignee,
              hint: 'Contractor or engineer name',
              errorText: err(_assignee, 'Enter who should fix this'),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 14),
            const Text('Fix by', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: _C.muted)),
            const SizedBox(height: 6),
            _DateButton(date: _due, onTap: _pickDue),
            const SizedBox(height: 14),
            Row(
              children: [
                Text('Photos / files (${_files.length}/5)',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: _C.muted)),
                const Spacer(),
                TextButton.icon(
                  onPressed: _files.length >= 5 ? null : _pickFiles,
                  icon: const Icon(Icons.attach_file, size: 16),
                  label: const Text('Attach'),
                ),
              ],
            ),
            ..._files.map((f) => ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.image_outlined, size: 18),
              title: Text(f.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5)),
              trailing: IconButton(
                icon: const Icon(Icons.close, size: 16),
                onPressed: () => setState(() => _files.remove(f)),
              ),
            )),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _C.text,
                      side: const BorderSide(color: _C.line),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: _submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: _C.teal,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Submit defect', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ═════════════════════════ Edit dialog ═════════════════════════

class _EditDialog extends StatefulWidget {
  const _EditDialog({required this.defect});
  final DefectRecord defect;

  @override
  State<_EditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends State<_EditDialog> {
  late final _location = TextEditingController(text: widget.defect.location);
  late final _desc = TextEditingController(text: widget.defect.description);
  late final _code = TextEditingController(text: widget.defect.govtCode);
  late final _assignee = TextEditingController(text: widget.defect.assignedTo.name);
  late String _stage = widget.defect.stage;
  late String _severity = widget.defect.severity;
  late DateTime _due = widget.defect.dueDate?.toLocal() ?? DateTime.now();
  String? _error;

  @override
  void dispose() {
    for (final c in [_location, _desc, _code, _assignee]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDue() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _due,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _due = picked);
  }

  void _save() {
    if (_location.text.trim().isEmpty || _desc.text.trim().isEmpty || _assignee.text.trim().isEmpty) {
      setState(() => _error = 'Location, description and assignee are required.');
      return;
    }
    Navigator.pop(context, {
      'stage': _stage,
      'location': _location.text.trim(),
      'description': _desc.text.trim(),
      'govtCode': _code.text.trim().isEmpty ? null : _code.text.trim(),
      'severity': _severity,
      'assignedToName': _assignee.text.trim(),
      'dueDate': _due.toIso8601String(),
    });
  }

  @override
  Widget build(BuildContext context) {
    final stageOptions = {..._stages, if (_stage.isNotEmpty) _stage}.toList();
    return AlertDialog(
      title: Text('Edit ${widget.defect.displayId}', style: const TextStyle(fontSize: 16)),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 12)),
                ),
              _Dropdown(label: 'Stage', value: _stage, options: stageOptions, onChanged: (v) => setState(() => _stage = v)),
              const SizedBox(height: 12),
              _Field(label: 'Location', controller: _location),
              const SizedBox(height: 12),
              _Dropdown(label: 'Severity', value: _severity, options: _severities, onChanged: (v) => setState(() => _severity = v)),
              const SizedBox(height: 12),
              _Field(label: 'Description', controller: _desc, maxLines: 3),
              const SizedBox(height: 12),
              _Field(label: 'Code reference', controller: _code),
              const SizedBox(height: 12),
              _Field(label: 'Assigned to', controller: _assignee),
              const SizedBox(height: 12),
              const Text('Fix by', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: _C.muted)),
              const SizedBox(height: 6),
              _DateButton(date: _due, onTap: _pickDue),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}