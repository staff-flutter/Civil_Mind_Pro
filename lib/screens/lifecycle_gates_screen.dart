import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../app_state.dart';
import '../models/lifecycle_gate_model.dart';
import '../user_role.dart';
import 'compliance_state.dart';
import 'compliance_ui.dart';
import '../models/project_classification_model.dart';

const _applicabilityOptions = ['PENDING', 'REQUIRED', 'NA'];

String _label(String v) => v == 'NA' ? 'N/A' : v[0] + v.substring(1).toLowerCase();

String _fmt(DateTime? d) {
  if (d == null) return '—';
  final l = d.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${l.year}-${two(l.month)}-${two(l.day)} ${two(l.hour)}:${two(l.minute)}';
}

class LifecycleGatesScreen extends StatefulWidget {
  final ComplianceState state;
  final AppState appState;
  const LifecycleGatesScreen({super.key, required this.state, required this.appState});

  @override
  State<LifecycleGatesScreen> createState() => _LifecycleGatesScreenState();
}

class _LifecycleGatesScreenState extends State<LifecycleGatesScreen> {
  AppState get app => widget.appState;

  String? _projectId;
  String? _selectedId;
  bool _attestVerified = false;
  bool _attestNoDeviation = false;
  bool _busy = false;
  final _notes = TextEditingController();
  final _naReason = TextEditingController();
  String? _apptId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (app.apiProjects.isEmpty) await app.fetchProjects(query: {'isActive': true, 'limit': 100});
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _notes.dispose();
    _naReason.dispose();
    super.dispose();
  }

  LifecycleGate? get _gate {
    for (final g in app.gates) {
      if (g.id == _selectedId) return g;
    }
    return null;
  }
  ProjectAppointment? get _appt {
    for (final a in app.appointments) {
      if (a.id == _apptId) return a;
    }
    return null;
  }
  /// First gate that isn't locked and isn't N/A.
  LifecycleGate? get _currentRequired {
    for (final g in app.gates) {
      if (!g.isLocked && g.applicability != 'NA') return g;
    }
    return null;
  }

  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: error ? Colors.red : Colors.green),
    );
  }

  Future<void> _selectProject(String id) async {
    setState(() {
      _projectId = id;
      _selectedId = null;
    });
    await Future.wait([app.loadGates(id), app.loadEvidenceFor(id),app.loadClassificationFor(id),]);
    if (!mounted) return;
    if (app.gates.isNotEmpty) _selectGate(app.gates.first.id);
  }

  void _selectGate(String id) {
    final g = app.gates.firstWhere((g) => g.id == id);
    setState(() {
     // if (_reg.text.isEmpty) _reg.text = app.currentUserReg ?? '';
      _selectedId = id;
      _attestVerified = false;
      _attestNoDeviation = false;
      _notes.text = g.notes;
      _naReason.text = g.naReason;
    });
  }

  List<String> _blockReasons(LifecycleGate g) {
    final r = <String>[];
    if (g.applicability == 'PENDING') r.add('Set applicability to Required or N/A.');
    if (g.applicability == 'NA' && g.naReason.trim().isEmpty) r.add('Give a reason for N/A.');
    if (g.applicability == 'REQUIRED') {
      final open = g.checklist.where((i) => !i.checked).length;
      if (open > 0) r.add('$open checklist item(s) not yet checked.');
    }
    return r;
  }

  Future<void> _initGates() async {
    setState(() => _busy = true);
    final err = await app.initGates(_projectId!);
    if (!mounted) return;
    setState(() => _busy = false);
    if (err == null && app.gates.isNotEmpty) _selectGate(app.gates.first.id);
    _snack(err ?? 'Lifecycle gates initialized', error: err != null);
  }

  Future<void> _saveDraft(LifecycleGate g) async {
    setState(() => _busy = true);
    final err = await app.saveGateDraft(_projectId!, g);
    if (!mounted) return;
    setState(() => _busy = false);
    _snack(err ?? 'Draft saved', error: err != null);
  }

  Future<void> _lock(LifecycleGate g) async {
    final a = _appt;
    if (a == null) {
      _snack('Select a verified appointment to sign as.', error: true);
      return;
    }
    setState(() => _busy = true);
    final err = await app.lockGate(_projectId!, g, {
      'notes': g.notes,
      'attestVerified': _attestVerified,
      'attestNoDeviation': _attestNoDeviation,
      'role': a.role,
      'registrationNumber': a.registrationNumber,
    });
    if (!mounted) return;
    setState(() => _busy = false);
    _snack(err ?? '${g.gateId} approved and locked.', error: err != null);
  }

  Future<void> _attach(LifecycleGate g) async {
    final result = await FilePicker.platform.pickFiles(withData: false);
    final f = result?.files.single;
    if (f == null || f.path == null) return;
    setState(() => _busy = true);
    final err = await app.attachEvidenceToGate(
        projectId: _projectId!, gate: g, filePath: f.path!, fileName: f.name);
    if (!mounted) return;
    setState(() => _busy = false);
    _snack(err ?? 'Evidence attached', error: err != null);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([widget.state, app]),
      builder: (context, _) {
        return CmPage(
          state: widget.state,
          title: 'Lifecycle Compliance Gates',
          children: [
            _projectPicker(),
            const SizedBox(height: 14),
            _content(),
          ],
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

  Widget _content() {
    if (_projectId == null) {
      return const CmBanner(
        title: 'Select a project',
        message: 'Choose a project above to view its lifecycle gates.',
        tone: CmTone.neutral,
      );
    }
    if (app.isLoadingGates) {
      return const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()));
    }
    if (app.gatesError != null) {
      return Text(app.gatesError!, style: const TextStyle(color: Colors.red));
    }
    if (app.gates.isEmpty) {
      return CmCard(
        title: 'No gates yet',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Lifecycle gates have not been initialized for this project.',
                style: TextStyle(fontSize: 12, color: CmColors.muted)),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _busy ? null : _initGates,
              child: _busy
                  ? const SizedBox(
                  width: 18, height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Initialize lifecycle gates'),
            ),
          ],
        ),
      );
    }

    final g = _gate;
    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 1000;
      final list = _gateList();
      final detail = g == null ? const SizedBox.shrink() : _detail(g);
      final control = g == null ? const SizedBox.shrink() : _control(g);

      if (!wide) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: 360, child: list),
            const SizedBox(height: 16),
            detail,
            const SizedBox(height: 16),
            control,
          ],
        );
      }
      return SizedBox(
        height: 640,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(width: 270, child: list),
            const SizedBox(width: 14),
            Expanded(child: SingleChildScrollView(child: detail)),
            const SizedBox(width: 14),
            SizedBox(width: 260, child: SingleChildScrollView(child: control)),
          ],
        ),
      );
    });
  }

  // ───────── gate list ─────────

  Widget _gateList() {
    final rows = <Widget>[];
    String? lastPhase;
    final required = _currentRequired;
    for (final g in app.gates) {
      if (g.phase != lastPhase) {
        lastPhase = g.phase;
        rows.add(Padding(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 6),
          child: Text(g.phase.toUpperCase(),
              style: const TextStyle(
                  fontSize: 9.5, fontWeight: FontWeight.bold, letterSpacing: 0.7, color: CmColors.muted)),
        ));
      }
      rows.add(_gateTile(g, g.id == _selectedId, g.id == required?.id));
    }

    return Container(
      decoration: BoxDecoration(
        color: CmColors.card,
        border: Border.all(color: CmColors.border),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Text('Lifecycle Gates',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: CmColors.text)),
          ),
          const Divider(height: 1, color: CmColors.border),
          Expanded(child: ListView(padding: EdgeInsets.zero, children: rows)),
        ],
      ),
    );
  }

  Widget _gateTile(LifecycleGate g, bool active, bool isRequired) {
    final (label, color) = g.isLocked
        ? ('Approved', CmColors.okFg)
        : g.needsReview
        ? ('Re-review', CmColors.warnFg)
        : g.applicability == 'NA'
        ? ('N/A', CmColors.muted)
        : isRequired
        ? ('Required', CmColors.dangerFg)
        : ('Future', CmColors.muted);

    return InkWell(
      onTap: () => _selectGate(g.id),
      child: Container(
        color: active ? const Color(0xFFE8F0FA) : Colors.transparent,
        padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 3, right: 8),
              child: Icon(
                g.isLocked
                    ? Icons.check_circle
                    : isRequired
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                size: 13,
                color: color,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${g.gateId} · ${g.title}',
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.35,
                        fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                        color: label == 'Future' ? CmColors.muted : CmColors.text,
                      )),
                  const SizedBox(height: 3),
                  Text(label, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: color)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ───────── gate detail ─────────

  Widget _detail(LifecycleGate g) {
    final reasons = _blockReasons(g);
    final attested = _attestVerified && _attestNoDeviation;
    final editable = !g.isLocked;
    final canApprove = editable && reasons.isEmpty && attested && _apptId != null && !_busy;
    final evidence = app.evidence.where((e) => g.evidenceIds.contains(e.id)).toList();
    final user = app.currentUser;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CmCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CmBadge(g.gateId, tone: CmTone.info),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(g.phase,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 10.5, color: CmColors.muted)),
                  ),
                  if (g.isLocked)
                    const CmBadge('LOCKED', tone: CmTone.ok)
                  else if (g.needsReview)
                    const CmBadge('RE-REVIEW', tone: CmTone.warn)
                  else if (g.id == _currentRequired?.id)
                      const CmBadge('HARD STOP', tone: CmTone.danger),
                ],
              ),
              const SizedBox(height: 10),
              Text(g.title,
                  style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold, color: CmColors.text)),
              if (g.needsReview && g.reviewReason != null) ...[
                const SizedBox(height: 10),
                CmBanner(title: 'Re-review required', message: g.reviewReason!, tone: CmTone.warn),
              ],
              if (reasons.isNotEmpty && editable) ...[
                const SizedBox(height: 12),
                CmBanner(title: 'Blocked', message: reasons.join('\n'), tone: CmTone.danger),
              ],
              const SizedBox(height: 16),
              IgnorePointer(
                ignoring: !editable,
                child: CmSelect<String>(
                  label: 'Applicability',
                  value: g.applicability,
                  options: _applicabilityOptions,
                  labelOf: _label,
                  onChanged: (v) => setState(() => g.applicability = v),
                ),
              ),
              if (g.applicability == 'NA') ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _naReason,
                  enabled: editable,
                  decoration: const InputDecoration(labelText: 'Reason for N/A'),
                  onChanged: (v) => setState(() => g.naReason = v),
                ),
              ],
              const SizedBox(height: 14),
              if (g.checklist.isEmpty)
                const Text('No checklist items for this gate.',
                    style: TextStyle(fontSize: 11.5, color: CmColors.muted)),
              ...g.checklist.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    border: Border.all(color: CmColors.border),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 22,
                        height: 22,
                        child: Checkbox(
                          value: item.checked,
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          onChanged: editable ? (v) => setState(() => item.checked = v ?? false) : null,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(item.label,
                            style: const TextStyle(fontSize: 11.5, color: CmColors.text, height: 1.4)),
                      ),
                    ],
                  ),
                ),
              )),
            ],
          ),
        ),
        const SizedBox(height: 14),
        CmCard(
          title: 'Evidence & Authenticated Sign-Off',
          trailing: CmGhostButton('Attach Evidence', onPressed: () {
            if (editable && !_busy) _attach(g);
          }),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (evidence.isEmpty)
                const CmEmpty(
                  title: 'No evidence attached',
                  subtitle: 'Attach actual files. Sign-off stores evidence IDs and SHA-256 hashes.',
                )
              else
                ...evidence.map((e) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.description_outlined, size: 14, color: CmColors.muted),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(e.originalName ?? '(unnamed file)',
                                style: const TextStyle(fontSize: 11.5, color: CmColors.text)),
                            Text('sha256:${e.sha256}',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 9.5, fontFamily: 'monospace', color: CmColors.muted)),
                          ],
                        ),
                      ),
                    ],
                  ),
                )),
              const SizedBox(height: 12),
              const Divider(height: 1, color: CmColors.border),
              const SizedBox(height: 12),
              const Text('Logged-in signatory', style: TextStyle(fontSize: 10.5, color: CmColors.muted)),
              const SizedBox(height: 3),
              Text('${user?.name ?? '—'} · ${user?.role.label ?? '—'}',
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: CmColors.text)),
              const SizedBox(height: 12),
              Builder(builder: (_) {
                final signers = app.appointments.where((a) => a.verified).toList();
                if (_apptId == null && signers.isNotEmpty) _apptId = signers.first.id;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<String>(
                      value: signers.any((a) => a.id == _apptId) ? _apptId : null,
                      isExpanded: true,
                      decoration: const InputDecoration(
                          labelText: 'Sign as (verified appointment)', isDense: true),
                      items: signers
                          .map((a) => DropdownMenuItem(
                        value: a.id,
                        child: Text('${a.role} · ${a.registrationNumber ?? '—'}',
                            overflow: TextOverflow.ellipsis),
                      ))
                          .toList(),
                      onChanged: editable ? (v) => setState(() => _apptId = v) : null,
                    ),
                    if (signers.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Text('No verified appointments. Add and verify one first.',
                            style: TextStyle(fontSize: 10.5, color: CmColors.dangerFg)),
                      ),
                  ],
                );
              }),
              const SizedBox(height: 14),
              const Text('NOTES / OBSERVATIONS',
                  style: TextStyle(
                      fontSize: 9.5, fontWeight: FontWeight.w600, letterSpacing: 0.6, color: CmColors.muted)),
              const SizedBox(height: 6),
              TextField(
                controller: _notes,
                enabled: editable,
                minLines: 3,
                maxLines: 5,
                style: const TextStyle(fontSize: 12.5),
                decoration: const InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderSide: BorderSide(color: CmColors.border)),
                  enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: CmColors.border)),
                ),
                onChanged: (v) => g.notes = v,
              ),
              if (editable) ...[
                const SizedBox(height: 14),
                _attestation(
                  _attestVerified,
                      (v) => setState(() => _attestVerified = v),
                  'I personally verified this gate against the current controlled project '
                      'documents and verified legal/source set.',
                ),
                const SizedBox(height: 8),
                _attestation(
                  _attestNoDeviation,
                      (v) => setState(() => _attestNoDeviation = v),
                  'No unauthorized deviation, blocking STOP-WORK, critical/major NCR or '
                      'unresolved work-blocking RFI is being concealed.',
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    CmGhostButton('Save Draft', onPressed: () {
                      if (!_busy) _saveDraft(g);
                    }),
                    CmPrimaryButton('Approve & Lock Gate', onPressed: canApprove ? () => _lock(g) : null),
                  ],
                ),
                if (_busy) const Padding(padding: EdgeInsets.only(top: 10), child: LinearProgressIndicator()),
                if (!attested)
                  const Padding(
                    padding: EdgeInsets.only(top: 10),
                    child: Text('Both attestations are required before a gate can be locked.',
                        style: TextStyle(fontSize: 10.5, color: CmColors.muted)),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _attestation(bool value, ValueChanged<bool> onChanged, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        border: Border.all(color: CmColors.border),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 22,
            height: 22,
            child: Checkbox(
              value: value,
              visualDensity: VisualDensity.compact,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              onChanged: (v) => onChanged(v ?? false),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(TextSpan(children: [
              TextSpan(
                  text: '$text  ',
                  style: const TextStyle(fontSize: 11, color: CmColors.text, height: 1.4)),
              const WidgetSpan(alignment: PlaceholderAlignment.middle, child: CmBadge('REQUIRED')),
            ])),
          ),
        ],
      ),
    );
  }

  // ───────── gate control panel ─────────

  Widget _control(LifecycleGate g) {
    final required = _currentRequired;
    final locked = app.gates.where((x) => x.isLocked).length;
    return CmCard(
      title: 'Gate Control',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CmKeyValue('Required gate', required?.gateId ?? 'NONE', bold: true),
          CmKeyValue('Gates locked', '$locked / ${app.gates.length}'),
          CmKeyValue('Open blockers', '${_blockReasons(g).length}',
              valueTone: _blockReasons(g).isEmpty || g.isLocked ? null : CmTone.danger),
          CmKeyValue('Status', g.status.replaceAll('_', ' ')),
          const SizedBox(height: 12),
          const Divider(height: 1, color: CmColors.border),
          const SizedBox(height: 12),
          if (g.isLocked) ...[
            Text('Approved by ${g.signedByName ?? '—'}'
                '${g.signedByRole != null ? ' · ${g.signedByRole}' : ''}',
                style: const TextStyle(fontSize: 10.5, color: CmColors.text, height: 1.4)),
            if (g.signedByReg != null)
              Text('Reg. ${g.signedByReg}', style: const TextStyle(fontSize: 10, color: CmColors.muted)),
            const SizedBox(height: 4),
            Text('at ${_fmt(g.signedAt)}', style: const TextStyle(fontSize: 10, color: CmColors.muted)),
          ] else
            Text(
              g.needsReview
                  ? 'Prior approval invalidated — re-review required.'
                  : 'No signed approval for this gate.',
              style: TextStyle(fontSize: 10.5, color: g.needsReview ? CmColors.warnFg : CmColors.muted),
            ),
        ],
      ),
    );
  }
}