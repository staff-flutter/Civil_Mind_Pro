import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../app_state.dart';
import '../models/inspection_lot_model.dart';
import '../models/lifecycle_gate_model.dart';
import '../models/project_classification_model.dart';
import 'compliance_state.dart' hide InspectionLot;
import 'compliance_ui.dart';
import 'package:file_picker/file_picker.dart';
import '../boq/boq_export.dart';
String _fmt(DateTime? d) {
  if (d == null) return '—';
  final l = d.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${l.year}-${two(l.month)}-${two(l.day)} ${two(l.hour)}:${two(l.minute)}';
}

class InspectionLotsScreen extends StatefulWidget {
  final ComplianceState state;
  final AppState appState;
  const InspectionLotsScreen({super.key, required this.state, required this.appState});

  @override
  State<InspectionLotsScreen> createState() => _InspectionLotsScreenState();
}

class _InspectionLotsScreenState extends State<InspectionLotsScreen> {
  AppState get app => widget.appState;

  String? _projectId;
  String? _gateFilter; // gate business code; null = all
  bool _busy = false;
  final regC = TextEditingController();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (app.apiProjects.isEmpty) await app.fetchProjects(query: {'isActive': true, 'limit': 100});
      if (mounted) setState(() {});
    });
  }
  Future<void> _refresh() async {
    if (_projectId == null) {
      // No project selected yet: reload the project list instead
      await app.fetchProjects(query: {'isActive': true, 'limit': 100});
      return;
    }
    await Future.wait([
      app.loadGates(_projectId!),
      app.loadLots(_projectId!, gateId: _gateFilter),
      app.loadEvidenceFor(_projectId!),
      app.loadClassificationFor(_projectId!),
    ]);
  }
  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: error ? Colors.red : Colors.green),
    );
  }

  Future<void> _selectProject(String id) async {
    setState(() {
      _projectId = id;
      _gateFilter = null;
    });
    await Future.wait([app.loadGates(id), app.loadLots(id), app.loadEvidenceFor(id), app.loadClassificationFor(id),]);
  }

  Future<void> _reload() async {
    if (_projectId != null) await app.loadLots(_projectId!, gateId: _gateFilter);
  }

  String _gateTitle(String code) {
    for (final g in app.gates) {
      if (g.gateId == code) return '$code · ${g.title}';
    }
    return code;
  }

  Future<void> _newLot() async {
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
      builder: (_) => _LotDialog(gates: app.gates, initialGate: _gateFilter),
    );
    if (body == null || !mounted) return;
    setState(() => _busy = true);
    final err = await app.createLot(_projectId!, body, reloadGateId: _gateFilter);
    if (!mounted) return;
    setState(() => _busy = false);
    _snack(err ?? 'Inspection lot created', error: err != null);
  }

  Future<void> _edit(InspectionLot lot) async {
    final body = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _LotDialog(gates: app.gates, lot: lot),
    );
    if (body == null || !mounted) return;
    lot.lotType = body['lotType'] as String;
    lot.location = body['location'] as String;
    lot.drawingRev = (body['drawingRev'] ?? '') as String;
    lot.itpRef = (body['itpRef'] ?? '') as String;
    lot.criteriaRef = (body['criteriaRef'] ?? '') as String;
    lot.notes = (body['notes'] ?? '') as String;
    setState(() => _busy = true);
    final err = await app.updateLot(_projectId!, lot);
    if (!mounted) return;
    setState(() => _busy = false);
    _snack(err ?? 'Lot updated', error: err != null);
  }

  Future<void> _attach(InspectionLot lot) async {
    final result = await FilePicker.platform.pickFiles(withData: false);
    final f = result?.files.single;
    if (f == null || f.path == null) return;
    setState(() => _busy = true);
    final err = await app.attachEvidenceToLot(
        projectId: _projectId!, lot: lot, filePath: f.path!, fileName: f.name);
    if (!mounted) return;
    setState(() => _busy = false);
    _snack(err ?? 'Evidence attached', error: err != null);
  }

  Future<void> _release(InspectionLot lot) async {
    final result = await showDialog<({String notes, String role, String reg})>(
      context: context,
      builder: (_) => _ReleaseDialog(lot: lot, appointments: app.appointments),
    );
    if (result == null || !mounted) return;
    setState(() => _busy = true);
    final err = await app.releaseLot(_projectId!, lot,
        notes: result.notes, role: result.role, registrationNumber: result.reg);
    if (!mounted) return;
    setState(() => _busy = false);
    _snack(err ?? 'Lot released', error: err != null);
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
            title: 'Repeatable Inspection Lots',
            children: [
              _projectPicker(),
              const SizedBox(height: 14),
              CmCard(
                title: 'Repeatable Inspection Lots',
                subtitle: 'Each footing, pour, floor, waterproofing area or concealed-service '
                    'inspection should have its own record.',
                trailing: CmGhostButton('New Inspection Lot', onPressed: () {
                  if (!_busy) _newLot();
                }),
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
    if (_projectId == null) {
      return const CmEmpty(
        title: 'Select a project',
        subtitle: 'Choose a project above to see its inspection lots.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String?>(
          value: _gateFilter,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Filter by gate'),
          items: [
            const DropdownMenuItem<String?>(value: null, child: Text('All gates')),
            ...app.gates.map((g) => DropdownMenuItem<String?>(
              value: g.gateId,
              child: Text('${g.gateId} · ${g.title}', overflow: TextOverflow.ellipsis),
            )),
          ],
          onChanged: (v) {
            setState(() => _gateFilter = v);
            _reload();
          },
        ),
        const SizedBox(height: 12),
        if (_busy) const Padding(padding: EdgeInsets.only(bottom: 10), child: LinearProgressIndicator()),
        if (app.isLoadingLots)
          const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()))
        else if (app.lotsError != null)
          Text(app.lotsError!, style: const TextStyle(color: Colors.red, fontSize: 12))
        else if (app.lots.isEmpty)
            const CmEmpty(
              title: 'No inspection lots yet',
              subtitle: 'Create lots against Foundation, Superstructure or Finishes / MEP gates.',
            )
          else
            ...app.lots.map(_lotRow),
      ],
    );
  }

  Widget _lotRow(InspectionLot lot) {
    final tone = lot.isReleased
        ? CmTone.ok
        : lot.isBlocked
        ? CmTone.danger
        : CmTone.neutral;
    final label = lot.isReleased ? 'Released' : (lot.isBlocked ? 'Blocked' : 'Draft');
    final editable = !lot.isReleased;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: CmColors.border),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CmBadge(lot.id.length > 6 ? 'LOT-${lot.id.substring(lot.id.length - 6).toUpperCase()}' : lot.id,
                  tone: CmTone.info),
              const SizedBox(width: 8),
              Expanded(
                child: Text(lot.lotType,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: CmColors.text)),
              ),
              const SizedBox(width: 8),
              CmBadge(label, tone: tone),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${_gateTitle(lot.gateId)} · ${lot.location} · ${lot.evidenceIds.length} evidence object(s)',
            style: const TextStyle(fontSize: 10.5, color: CmColors.muted),
          ),
          if (lot.drawingRev.isNotEmpty || lot.itpRef.isNotEmpty || lot.criteriaRef.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                [
                  if (lot.drawingRev.isNotEmpty) 'Drawing rev ${lot.drawingRev}',
                  if (lot.itpRef.isNotEmpty) 'ITP ${lot.itpRef}',
                  if (lot.criteriaRef.isNotEmpty) 'Criteria ${lot.criteriaRef}',
                ].join(' · '),
                style: const TextStyle(fontSize: 10.5, color: CmColors.muted),
              ),
            ),
          if (lot.notes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(lot.notes, style: const TextStyle(fontSize: 11, color: CmColors.text)),
            ),
          if (lot.isReleased)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Released by ${lot.signedByName ?? '—'}'
                    '${lot.signedByRole != null ? ' · ${lot.signedByRole}' : ''}'
                    '${lot.signedByReg != null ? ' · Reg. ${lot.signedByReg}' : ''} · ${_fmt(lot.signedAt)}',
                style: const TextStyle(fontSize: 10, color: CmColors.muted),
              ),
            ),
          if (editable) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                CmGhostButton('Edit', onPressed: () {
                  if (!_busy) _edit(lot);
                }),
                CmGhostButton('Attach Evidence', onPressed: () {
                  if (!_busy) _attach(lot);
                }),
                CmPrimaryButton('Accept & Release', onPressed: _busy ? null : () => _release(lot)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ReleaseDialog extends StatefulWidget {
  final InspectionLot lot;
  final List<ProjectAppointment> appointments;
  const _ReleaseDialog({required this.lot, required this.appointments});
  @override
  State<_ReleaseDialog> createState() => _ReleaseDialogState();
}

class _ReleaseDialogState extends State<_ReleaseDialog> {
  late final _notes = TextEditingController(text: widget.lot.notes);
  ProjectAppointment? _selected;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Accept & release lot', style: TextStyle(fontSize: 15)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<ProjectAppointment>(
              value: _selected,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Sign as (verified appointment)'),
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
              controller: _notes,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Release notes (optional)'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: _selected == null
              ? null
              : () => Navigator.pop(context, (
          notes: _notes.text,
          role: _selected!.role,
          reg: _selected!.registrationNumber,
          )),
          child: const Text('Release'),
        ),
      ],
    );
  }
}

// ───────────────────────── Create / edit dialog ─────────────────────────

class _LotDialog extends StatefulWidget {
  final List<LifecycleGate> gates;
  final InspectionLot? lot;      // null = create
  final String? initialGate;
  const _LotDialog({required this.gates, this.lot, this.initialGate});

  @override
  State<_LotDialog> createState() => _LotDialogState();
}

class _LotDialogState extends State<_LotDialog> {
  late final _type = TextEditingController(text: widget.lot?.lotType ?? '');
  late final _location = TextEditingController(text: widget.lot?.location ?? '');
  late final _drawing = TextEditingController(text: widget.lot?.drawingRev ?? '');
  late final _itp = TextEditingController(text: widget.lot?.itpRef ?? '');
  late final _criteria = TextEditingController(text: widget.lot?.criteriaRef ?? '');
  late final _notes = TextEditingController(text: widget.lot?.notes ?? '');
  late String? _gateId = widget.lot?.gateId ??
      (widget.gates.any((g) => g.gateId == widget.initialGate)
          ? widget.initialGate
          : (widget.gates.isNotEmpty ? widget.gates.first.gateId : null));
  String? _error;

  bool get _isEdit => widget.lot != null;

  @override
  void dispose() {
    for (final c in [_type, _location, _drawing, _itp, _criteria, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() {
    if (_gateId == null) {
      setState(() => _error = 'Choose a gate.');
      return;
    }
    if (_type.text.trim().isEmpty || _location.text.trim().isEmpty) {
      setState(() => _error = 'Lot reference and location are required.');
      return;
    }
    Navigator.pop(context, {
      if (!_isEdit) 'gateId': _gateId,
      'lotType': _type.text.trim(),
      'location': _location.text.trim(),
      'drawingRev': _drawing.text.trim(),
      'itpRef': _itp.text.trim(),
      'criteriaRef': _criteria.text.trim(),
      'notes': _notes.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEdit ? 'Edit inspection lot' : 'New inspection lot', style: const TextStyle(fontSize: 15)),
      content: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 420, maxHeight: MediaQuery.of(context).size.height * 0.7),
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
              DropdownButtonFormField<String>(
                value: _gateId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Gate'),
                items: widget.gates
                    .map((g) => DropdownMenuItem(
                  value: g.gateId,
                  child: Text('${g.gateId} · ${g.title}', maxLines: 1, overflow: TextOverflow.ellipsis),
                ))
                    .toList(),
                onChanged: _isEdit ? null : (v) => setState(() => _gateId = v),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _type,
                decoration: const InputDecoration(
                    labelText: 'Lot reference / type', hintText: 'e.g. Footing F-12 pour'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _location,
                decoration: const InputDecoration(
                    labelText: 'Location / grid', hintText: 'e.g. Grid C3–C4, Level B1'),
              ),
              const SizedBox(height: 12),
              TextField(controller: _drawing, decoration: const InputDecoration(labelText: 'Drawing revision (optional)')),
              const SizedBox(height: 12),
              TextField(controller: _itp, decoration: const InputDecoration(labelText: 'ITP reference (optional)')),
              const SizedBox(height: 12),
              TextField(controller: _criteria, decoration: const InputDecoration(labelText: 'Acceptance criteria ref (optional)')),
              const SizedBox(height: 12),
              TextField(
                controller: _notes,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Notes (optional)'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(onPressed: _submit, child: Text(_isEdit ? 'Save' : 'Create lot')),
      ],
    );
  }
}