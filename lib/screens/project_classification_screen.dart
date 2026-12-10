import 'package:flutter/material.dart';
import '../app_state.dart';

import '../models/project_classification_model.dart';
import '../widgets/project_record.dart';
import 'compliance_state.dart' hide ProjectRecord;
import 'compliance_ui.dart';

const _highRiseOptions = ['PENDING', 'YES', 'NO'];
const _fireNocOptions = ['PENDING', 'REQUIRED', 'NA'];
const _routeOptions = ['PENDING', 'COMPLETION', 'OCCUPANCY', 'PROFESSIONAL_DETERMINATION'];

// TODO: replace with the exact values of the backend's IProfessionalRole enum.
// A wrong value here will make "Add appointment" fail with a 400.
const _appointmentRoles = [
  'Registered Architect / Engineer',
  'Registered Structural Engineer',
  'Registered Construction Engineer',
  'Quality Auditor',
  'Fire & Life Safety Consultant',
  'MEP Lead',
];

String _label(String v) =>
    v.split('_').map((w) => w[0] + w.substring(1).toLowerCase()).join(' ');

String _fmt(DateTime? d) {
  if (d == null) return '';
  final l = d.toLocal();
  return '${l.year}-${l.month.toString().padLeft(2, '0')}-${l.day.toString().padLeft(2, '0')}';
}

class ProjectClassificationScreen extends StatefulWidget {
  final ComplianceState state;
  final AppState appState;
  const ProjectClassificationScreen({super.key, required this.state, required this.appState});

  @override
  State<ProjectClassificationScreen> createState() => _ProjectClassificationScreenState();
}

class _ProjectClassificationScreenState extends State<ProjectClassificationScreen> {
  AppState get app => widget.appState;

  String? _projectId;
  int _version = 0; // bumps whenever loaded data should refresh the fields
  bool _saving = false;

  final _occupancy = TextEditingController();
  final _height = TextEditingController();
  final _storeys = TextEditingController();
  final _units = TextEditingController();
  final _area = TextEditingController();
  final _permitNo = TextEditingController();
  final _drawingRev = TextEditingController();
  DateTime? _permitValidTo;
  String _highRise = 'PENDING';
  String _fireNoc = 'PENDING';
  String _route = 'PENDING';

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
    for (final c in [_occupancy, _height, _storeys, _units, _area, _permitNo, _drawingRev]) {
      c.dispose();
    }
    super.dispose();
  }

  ProjectRecord? get _project {
    for (final p in app.apiProjects) {
      if (p.id == _projectId) return p;
    }
    return null;
  }

  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: error ? Colors.red : Colors.green),
    );
  }

  Future<void> _selectProject(String id) async {
    setState(() => _projectId = id);
    await app.loadClassificationFor(id);
    if (!mounted) return;
    _fillFromState();
  }

  void _fillFromState() {
    final c = app.classification;
    String s(Object? v) => v == null ? '' : v.toString();
    setState(() {
      _occupancy.text = s(c?.occupancyType);
      _height.text = s(c?.buildingHeight);
      _storeys.text = s(c?.numberOfStoreys);
      _units.text = s(c?.dwellingUnits);
      // Default built-up area to the project's value when nothing is saved yet.
      _area.text = c?.builtUpArea != null ? s(c!.builtUpArea) : s(_project?.builtUpArea);
      _permitNo.text = s(c?.permitNumber);
      _drawingRev.text = s(c?.controlledDrawingRevision);
      _permitValidTo = c?.permitValidTo;
      _highRise = c?.highRiseDetermination ?? 'PENDING';
      _fireNoc = c?.fireNocApplicability ?? 'PENDING';
      _route = c?.completionRoute ?? 'PENDING';
      _version++;
    });
  }

  Future<void> _save() async {
    if (_projectId == null) return;
    String? orNull(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

    setState(() => _saving = true);
    final err = await app.saveClassification(_projectId!, {
      'occupancyType': orNull(_occupancy),
      'buildingHeight': double.tryParse(_height.text.trim()),
      'numberOfStoreys': int.tryParse(_storeys.text.trim()),
      'dwellingUnits': int.tryParse(_units.text.trim()),
      'builtUpArea': double.tryParse(_area.text.trim()),
      'permitNumber': orNull(_permitNo),
      'permitValidTo': _permitValidTo?.toIso8601String(),
      'controlledDrawingRevision': orNull(_drawingRev),
      'highRiseDetermination': _highRise,
      'fireNocApplicability': _fireNoc,
      'completionRoute': _route,
    });
    if (!mounted) return;
    setState(() => _saving = false);
    _snack(err ?? 'Classification saved', error: err != null);
  }

  Future<void> _pickPermitDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _permitValidTo ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _permitValidTo = picked);
  }

  Widget _field(String label, TextEditingController c, {bool number = false}) {
    return KeyedSubtree(
      key: ValueKey('$_version-$label'),
      child: CmField(
        label: label,
        initialValue: c.text,
        onChanged: (v) => c.text = v,
      ),
    );
  }

  Widget _select(String label, String value, List<String> options, ValueChanged<String> onChanged,
      {String? helper}) {
    return CmSelect<String>(
      label: label,
      value: value,
      options: options,
      labelOf: _label,
      helper: helper,
      onChanged: (v) => setState(() => onChanged(v)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([widget.state, app]),
      builder: (context, _) {
        return CmPage(
          state: widget.state,
          title: 'Project Classification & Appointments',
          children: [
            _projectPicker(),
            const SizedBox(height: 14),
            if (_projectId == null)
              const CmBanner(
                title: 'Select a project',
                message: 'Choose a project above to view or record its classification and appointments.',
                tone: CmTone.neutral,
              )
            else if (app.isLoadingClassification)
              const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
                if (app.classificationError != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(app.classificationError!, style: const TextStyle(color: Colors.red)),
                  ),
                CmSplit(
                  sideWidth: 330,
                  main: _classificationCard(),
                  side: _appointmentsPanel(),
                ),
              ],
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
          .map((p) => DropdownMenuItem(
        value: p.id,
        child: Text(p.projectName, overflow: TextOverflow.ellipsis),
      ))
          .toList(),
      onChanged: (v) {
        if (v != null) _selectProject(v);
      },
    );
  }

  Widget _classificationCard() {
    final p = _project;
    return CmCard(
      title: app.classification == null
          ? 'Project Classification Record (not created yet)'
          : 'Project Classification Record',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (p != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(
                '${p.projectName} · ${p.siteAddress ?? ''}',
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ),
          CmRow(
            left: _field('Occupancy / proposed use', _occupancy),
            right: _field('Building height (m)', _height),
          ),
          const SizedBox(height: 14),
          CmRow(
            left: _field('Storeys', _storeys),
            right: _field('Dwelling units / occupancies', _units),
          ),
          const SizedBox(height: 14),
          CmRow(
            left: _field('Built-up area (sq.m)', _area),
            right: _field('Permit number', _permitNo),
          ),
          const SizedBox(height: 14),
          CmRow(
            left: OutlinedButton(
              onPressed: _pickPermitDate,
              child: Text('Permit valid to: ${_permitValidTo == null ? '—' : _fmt(_permitValidTo)}'),
            ),
            right: _field('Current controlled drawing revision', _drawingRev),
          ),
          const SizedBox(height: 18),
          CmRow(
            left: _select('High-rise determination', _highRise, _highRiseOptions, (v) => _highRise = v,
                helper: 'Professional determination; no threshold is hard-coded.'),
            right: _select('Fire NOC applicability', _fireNoc, _fireNocOptions, (v) => _fireNoc = v),
          ),
          const SizedBox(height: 14),
          CmRow(
            left: _select('Completion / occupancy route', _route, _routeOptions, (v) => _route = v),
          ),
          const SizedBox(height: 16),
          const CmBanner(
            title: 'No automatic legal conclusion',
            message: 'Height, use and area are recorded here, but applicability decisions '
                'are released only through the signed Project Classification gate.',
            tone: CmTone.neutral,
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Text(app.classification == null ? 'Create classification' : 'Save changes'),
          ),
        ],
      ),
    );
  }

  Widget _appointmentsPanel() {
    return CmCard(
      title: 'Professional Appointments',
      trailing: CmGhostButton('Add Appointment', onPressed: _addAppointment),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (app.appointments.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text('No appointments recorded yet.',
                  style: TextStyle(fontSize: 12, color: CmColors.muted)),
            ),
          ...app.appointments.map(_appointmentRow),
          const SizedBox(height: 12),
          const Divider(height: 1, color: CmColors.border),
          const SizedBox(height: 12),
          const Text(
            'Production sign-off must resolve the logged-in identity to a server-side project '
                'appointment. A typed name or dropdown role must never be sufficient.',
            style: TextStyle(fontSize: 10.5, color: CmColors.muted, height: 1.45),
          ),
        ],
      ),
    );
  }

  Widget _appointmentRow(ProjectAppointment a) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.role,
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w600, color: CmColors.text)),
                const SizedBox(height: 2),
                Text(
                  '${a.name}${a.registrationNumber != null ? ' · ${a.registrationNumber}' : ''}',
                  style: const TextStyle(fontSize: 10.5, color: CmColors.muted),
                ),
                if (a.validTo != null)
                  Text('Valid to ${_fmt(a.validTo)}',
                      style: const TextStyle(fontSize: 10.5, color: CmColors.muted)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              CmBadge(a.verified ? 'VERIFIED' : 'UNVERIFIED',
                  tone: a.verified ? CmTone.ok : CmTone.danger),
              if (!a.verified)
                TextButton(
                  style: TextButton.styleFrom(
                      padding: EdgeInsets.zero, minimumSize: const Size(0, 28)),
                  onPressed: () => _verify(a),
                  child: const Text('Verify', style: TextStyle(fontSize: 11)),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _verify(ProjectAppointment a) async {
    final err = await app.verifyAppointment(_projectId!, a.id);
    if (!mounted) return;
    _snack(err ?? 'Appointment verified', error: err != null);
  }

  Future<void> _addAppointment() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => const _AppointmentDialog(),
    );
    if (result == null || _projectId == null) return;
    final err = await app.createAppointment(_projectId!, {...result, 'userId': app.currentUser?.id});
    if (!mounted) return;
    _snack(err ?? 'Appointment added', error: err != null);
  }
}

class _AppointmentDialog extends StatefulWidget {
  const _AppointmentDialog();

  @override
  State<_AppointmentDialog> createState() => _AppointmentDialogState();
}

class _AppointmentDialogState extends State<_AppointmentDialog> {
  final _name = TextEditingController();
  final _reg = TextEditingController();
  final _notes = TextEditingController();
  String _role = _appointmentRoles.first;
  DateTime? _from;
  DateTime? _to;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _reg.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pick(bool isFrom) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: (isFrom ? _from : _to) ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => isFrom ? _from = picked : _to = picked);
  }

  void _submit() {
    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'Professional name is required.');
      return;
    }
    Navigator.pop(context, {
      'role': _role,
      'name': _name.text.trim(),
      if (_reg.text.trim().isNotEmpty) 'registrationNumber': _reg.text.trim(),
      if (_from != null) 'validFrom': _from!.toIso8601String(),
      if (_to != null) 'validTo': _to!.toIso8601String(),
      if (_notes.text.trim().isNotEmpty) 'scopeNotes': _notes.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add appointment', style: TextStyle(fontSize: 15)),
      content: SizedBox(
        width: 380,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 12)),
                ),
              DropdownButtonFormField<String>(
                value: _role,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Role'),
                items: _appointmentRoles
                    .map((r) => DropdownMenuItem(value: r, child: Text(r,overflow: TextOverflow.ellipsis,)))
                    .toList(),
                onChanged: (v) => setState(() => _role = v ?? _role),
              ),
              const SizedBox(height: 12),
              TextField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Professional name')),
              const SizedBox(height: 12),
              TextField(
                  controller: _reg,
                  decoration:
                  const InputDecoration(labelText: 'Statutory registration number')),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                        onPressed: () => _pick(true),
                        child: Text('From: ${_from == null ? '—' : _fmt(_from)}')),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                        onPressed: () => _pick(false),
                        child: Text('To: ${_to == null ? '—' : _fmt(_to)}')),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _notes,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Scope notes (optional)'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(onPressed: _submit, child: const Text('Add appointment')),
      ],
    );
  }
}