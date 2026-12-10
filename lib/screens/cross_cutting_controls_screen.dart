import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../app_state.dart';
import '../models/inspection_lot_model.dart';
import '../models/lifecycle_gate_model.dart';
import '../models/project_classification_model.dart';
import '../models/project_control.dart';
// compliance_state.dart also defines InspectionLot / ProjectRecord; hide them to avoid ambiguity.
import 'compliance_state.dart' hide InspectionLot, ProjectRecord;
import 'compliance_ui.dart';

const _types = ['STOP', 'CHANGE', 'NCR', 'RFI'];
const _severities = ['LOW', 'MEDIUM', 'HIGH', 'CRITICAL'];

String _typeLabel(String t) => t == 'STOP' ? 'STOP-WORK' : t;

String _fmt(DateTime? d) {
  if (d == null) return '—';
  final l = d.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${l.year}-${two(l.month)}-${two(l.day)} ${two(l.hour)}:${two(l.minute)}';
}

class CrossCuttingControlsScreen extends StatefulWidget {
  final ComplianceState state;
  final AppState appState;
  const CrossCuttingControlsScreen({super.key, required this.state, required this.appState});

  @override
  State<CrossCuttingControlsScreen> createState() => _CrossCuttingControlsScreenState();
}

class _CrossCuttingControlsScreenState extends State<CrossCuttingControlsScreen> {
  AppState get app => widget.appState;

  String? _projectId;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (app.apiProjects.isEmpty) await app.fetchProjects(query: {'isActive': true, 'limit': 100});
      if (mounted) setState(() {});
    });
  }

  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: error ? Colors.red : Colors.green),
    );
  }

  Future<void> _selectProject(String id) async {
    setState(() => _projectId = id);
    app.resetControlFilters();
    await Future.wait([
      app.loadControls(id),
      app.loadGates(id),
      app.loadLots(id),
      app.loadEvidenceFor(id),
      app.loadClassificationFor(id),
    ]);
  }
  Future<void> _refresh() async {
    if (_projectId == null) {
      // No project selected yet: reload the project list instead
      await app.fetchProjects(query: {'isActive': true, 'limit': 100});
      return;
    }
    await Future.wait([
      app.loadControls(_projectId!),
      app.loadGates(_projectId!),
      app.loadLots(_projectId!),
      app.loadEvidenceFor(_projectId!),
      app.loadClassificationFor(_projectId!),
    ]);
  }
  Future<void> _raise(String type) async {
    if (_projectId == null) {
      _snack('Select a project first', error: true);
      return;
    }
    if (app.gates.isEmpty) {
      _snack('Initialize lifecycle gates for this project first', error: true);
      return;
    }
    final body = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _RaiseDialog(type: type, gates: app.gates, lots: app.lots),
    );
    if (body == null || !mounted) return;
    setState(() => _busy = true);
    final err = await app.raiseControl(_projectId!, body);
    if (!mounted) return;
    setState(() => _busy = false);
    _snack(err ?? '${_typeLabel(type)} raised', error: err != null);
  }

  Future<void> _close(ProjectControl c) async {
    final result = await showDialog<_CloseResult>(
      context: context,
      builder: (_) => _CloseDialog(control: c, appointments: app.appointments),
    );
    if (result == null || !mounted) return;
    setState(() => _busy = true);
    final err = await app.closeControl(
      projectId: _projectId!,
      control: c,
      resolution: result.resolution,
      role: result.role,
      registrationNumber: result.registrationNumber,
      files: result.files,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    _snack(err ?? 'Control closed', error: err != null);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([widget.state, app]),
      builder: (context, _) {
        return RefreshIndicator(
          onRefresh: _refresh,
          child: CmPage(
            state: widget.state,
            title: 'Cross-Cutting Controls',
            children: [
              _projectPicker(),
              const SizedBox(height: 14),
              CmCard(
                title: 'Cross-Cutting Controls',
                trailing: Wrap(
                  spacing: 8,
                  children: [
                    CmPrimaryButton('Raise STOP',
                        color: CmColors.dangerFg, onPressed: _busy ? null : () => _raise('STOP')),
                    CmGhostButton('Raise Change', onPressed: () {
                      if (!_busy) _raise('CHANGE');
                    }),
                    CmGhostButton('Raise NCR', onPressed: () {
                      if (!_busy) _raise('NCR');
                    }),
                    CmGhostButton('Raise RFI', onPressed: () {
                      if (!_busy) _raise('RFI');
                    }),
                  ],
                ),
                child: _body(),
              ),
            ],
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

  Widget _body() {
    final open = app.controls.where((c) => c.isOpen).toList();
    final closed = app.controls.where((c) => !c.isOpen).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const CmBanner(
          message: 'Global logic: changes invalidate downstream approvals, critical/major '
              'STOP/NCR controls block affected gates, work-blocking RFIs stay active '
              'until technically answered. Closure requires actual evidence and an '
              'authorized logged-in role.',
          tone: CmTone.info,
        ),
        const SizedBox(height: 18),
        if (_projectId != null) ...[
          DropdownButtonFormField<String?>(
            value: app.controlsTypeFilter,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Filter by type'),
            items: [
              const DropdownMenuItem<String?>(value: null, child: Text('All types')),
              ..._types.map((t) => DropdownMenuItem<String?>(value: t, child: Text(_typeLabel(t)))),
            ],
            onChanged: (v) => app.setControlFilters(_projectId!, type: v, search: app.controlsSearch),
          ),
          const SizedBox(height: 14),
        ],
        if (_projectId == null)
          const CmEmpty(title: 'Select a project', subtitle: 'Choose a project above to see its controls.')
        else if (app.isLoadingControls)
          const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()))
        else ...[
            if (_busy) const Padding(padding: EdgeInsets.only(bottom: 10), child: LinearProgressIndicator()),
            if (app.controlsError != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(app.controlsError!, style: const TextStyle(color: Colors.red, fontSize: 12)),
              ),
            const Text('Open controls',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: CmColors.text)),
            const SizedBox(height: 8),
            if (open.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 6),
                child: Text('No open controls.', style: TextStyle(fontSize: 11.5, color: CmColors.muted)),
              )
            else
              ...open.map(_row),
            const SizedBox(height: 18),
            const Text('Closed controls',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: CmColors.text)),
            const SizedBox(height: 8),
            if (closed.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 6),
                child: Text('No closed controls.', style: TextStyle(fontSize: 11.5, color: CmColors.muted)),
              )
            else
              ...closed.map(_row),
            if (app.controlsHasMore) ...[
              const SizedBox(height: 12),
              Center(
                child: app.isLoadingMoreControls
                    ? const CircularProgressIndicator()
                    : CmGhostButton(
                  app.controlsTotal != null
                      ? 'Load more (${app.controls.length}/${app.controlsTotal})'
                      : 'Load more',
                  onPressed: () => app.loadMoreControls(_projectId!),
                ),
              ),
            ],
          ],
      ],
    );
  }

  String _gateLabel(String code) {
    for (final g in app.gates) {
      if (g.gateId == code) return '$code · ${g.title}';
    }
    return code;
  }

  Widget _row(ProjectControl c) {
    final typeTone = switch (c.type) {
      'STOP' => CmTone.danger,
      'NCR' => CmTone.warn,
      'RFI' => CmTone.info,
      _ => CmTone.neutral,
    };
    final shortId = c.id.length > 6 ? c.id.substring(c.id.length - 6).toUpperCase() : c.id;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: CmColors.border),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              CmBadge(_typeLabel(c.type), tone: typeTone),
              CmBadge('${c.type}-$shortId', tone: CmTone.neutral),
              CmBadge(c.severity, tone: (c.severity == 'LOW') ? CmTone.neutral : CmTone.warn),
              if (c.isBlocking) const CmBadge('BLOCKING', tone: CmTone.danger),
            ],
          ),
          const SizedBox(height: 8),
          Text(c.description,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: CmColors.text, height: 1.4)),
          const SizedBox(height: 6),
          Text(
            'From ${_gateLabel(c.affectedFromGateId)} · raised ${_fmt(c.createdAt)}'
                '${c.evidenceIds.isEmpty ? '' : ' · ${c.evidenceIds.length} evidence object(s)'}',
            style: const TextStyle(fontSize: 10, color: CmColors.muted),
          ),
          if (!c.isOpen) ...[
            const SizedBox(height: 8),
            CmBanner(
              message: 'Closure: ${c.resolution ?? '—'}\n'
                  'Closed by ${c.closedByName ?? '—'}'
                  '${c.closedByRole != null ? ' · ${c.closedByRole}' : ''}'
                  '${c.closedByReg != null ? ' · Reg. ${c.closedByReg}' : ''} · ${_fmt(c.closedAt)}',
              tone: CmTone.ok,
            ),
          ] else ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: CmGhostButton('Close control', onPressed: () {
                if (!_busy) _close(c);
              }),
            ),
          ],
        ],
      ),
    );
  }
}

// ───────────────────────── Raise dialog ─────────────────────────

class _RaiseDialog extends StatefulWidget {
  final String type;
  final List<LifecycleGate> gates;
  final List<InspectionLot> lots;
  const _RaiseDialog({required this.type, required this.gates, required this.lots});

  @override
  State<_RaiseDialog> createState() => _RaiseDialogState();
}

class _RaiseDialogState extends State<_RaiseDialog> {
  final _desc = TextEditingController();
  late String _severity = widget.type == 'STOP' ? 'HIGH' : 'MEDIUM';
  late bool _blocks = widget.type == 'STOP';
  late String _gateId = widget.gates.first.gateId;
  String? _scopeId;
  String? _error;

  @override
  void dispose() {
    _desc.dispose();
    super.dispose();
  }

  void _submit() {
    if (_desc.text.trim().isEmpty) {
      setState(() => _error = 'A description is required.');
      return;
    }
    Navigator.pop(context, {
      'type': widget.type,
      'description': _desc.text.trim(),
      'severity': _severity,
      'blocksWork': _blocks,
      'affectedFromGateId': _gateId,
      if (_scopeId != null) 'scopeId': _scopeId,
    });
  }

  @override
  Widget build(BuildContext context) {
    final gateLots = widget.lots.where((l) => l.gateId == _gateId).toList();
    return AlertDialog(
      title: Text('Raise ${_typeLabel(widget.type)}', style: const TextStyle(fontSize: 15)),
      content: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 430, maxHeight: MediaQuery.of(context).size.height * 0.7),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 12)),
                ),
              TextField(
                controller: _desc,
                minLines: 3,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'What happened and why it matters',
                ),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: _severity,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Severity'),
                items: _severities.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                onChanged: (v) => setState(() => _severity = v ?? _severity),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: _gateId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Affects work from gate'),
                items: widget.gates
                    .map((g) => DropdownMenuItem(
                  value: g.gateId,
                  child: Text('${g.gateId} · ${g.title}', maxLines: 1, overflow: TextOverflow.ellipsis),
                ))
                    .toList(),
                onChanged: (v) => setState(() {
                  _gateId = v ?? _gateId;
                  _scopeId = null;
                }),
              ),
              if (gateLots.isNotEmpty) ...[
                const SizedBox(height: 14),
                DropdownButtonFormField<String?>(
                  value: _scopeId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Inspection lot (optional)'),
                  items: [
                    const DropdownMenuItem<String?>(value: null, child: Text('Whole gate')),
                    ...gateLots.map((l) => DropdownMenuItem<String?>(
                      value: l.id,
                      child: Text('${l.lotType} · ${l.location}', maxLines: 1, overflow: TextOverflow.ellipsis),
                    )),
                  ],
                  onChanged: (v) => setState(() => _scopeId = v),
                ),
              ],
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Blocks work', style: TextStyle(fontSize: 13)),
                subtitle: const Text('Affected gates cannot be locked while this is open.',
                    style: TextStyle(fontSize: 11)),
                value: _blocks,
                onChanged: (v) => setState(() => _blocks = v),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(onPressed: _submit, child: const Text('Raise')),
      ],
    );
  }
}

// ───────────────────────── Close dialog ─────────────────────────

class _CloseResult {
  final String resolution;
  final String role;
  final String registrationNumber;
  final List<({String path, String name})> files;
  _CloseResult(this.resolution, this.role, this.registrationNumber, this.files);
}

class _CloseDialog extends StatefulWidget {
  final ProjectControl control;
  final List<ProjectAppointment> appointments;
  const _CloseDialog({required this.control, required this.appointments});

  @override
  State<_CloseDialog> createState() => _CloseDialogState();
}

class _CloseDialogState extends State<_CloseDialog> {
  final _resolution = TextEditingController();
  ProjectAppointment? _selected;
  final List<({String path, String name})> _files = [];
  String? _error;

  @override
  void dispose() {
    _resolution.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final result = await FilePicker.platform.pickFiles(withData: false, allowMultiple: true);
    if (result == null) return;
    setState(() {
      for (final f in result.files) {
        if (f.path != null) _files.add((path: f.path!, name: f.name));
      }
    });
  }

  void _submit() {
    if (_selected == null) {
      setState(() => _error = 'Choose the verified appointment you are closing as.');
      return;
    }
    if (_resolution.text.trim().isEmpty) {
      setState(() => _error = 'Closure requires a recorded technical answer.');
      return;
    }
    if (_files.isEmpty && widget.control.evidenceIds.isEmpty) {
      setState(() => _error = 'Attach at least one evidence file.');
      return;
    }
    Navigator.pop(context, _CloseResult(
      _resolution.text.trim(),
      _selected!.role,
      _selected!.registrationNumber?? '',
      _files,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Close control', style: TextStyle(fontSize: 15)),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 12)),
                ),
              DropdownButtonFormField<ProjectAppointment>(
                value: _selected,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Close as (verified appointment)'),
                items: widget.appointments
                    .where((a) => a.isValid && a.verifiedAt != null)
                    .map((a) => DropdownMenuItem(
                  value: a,
                  child: Text('${a.role} · ${a.registrationNumber}',
                      overflow: TextOverflow.ellipsis),
                ))
                    .toList(),
                onChanged: (v) => setState(() => _selected = v),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _resolution,
                minLines: 3,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Technical answer / resolution',
                  helperText: 'Closure is signed with your logged-in identity.',
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _pick,
                icon: const Icon(Icons.attach_file, size: 18),
                label: const Text('Attach closure evidence'),
              ),
              ..._files.map((f) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.description_outlined, size: 16),
                title: Text(f.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                trailing: IconButton(
                  icon: const Icon(Icons.close, size: 16),
                  onPressed: () => setState(() => _files.remove(f)),
                ),
              )),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(onPressed: _submit, child: const Text('Close control')),
      ],
    );
  }
}