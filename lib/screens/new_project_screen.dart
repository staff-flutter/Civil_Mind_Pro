import 'package:civil_mind_pro/boq/boq_state.dart';
import 'package:flutter/material.dart';
import '../app_state.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

class NewProjectScreen extends StatefulWidget {
  final BoqState boqState;
  final AppState appState; // NEW — needed for organizationId + the real API call
  const NewProjectScreen({super.key, required this.boqState, required this.appState});

  @override
  State<NewProjectScreen> createState() => _NewProjectScreenState();
}

class _NewProjectScreenState extends State<NewProjectScreen> {
  final _formKey = GlobalKey<FormState>();
  final _projectNameCtrl = TextEditingController(); // NEW — backend requires this
  final _clientCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _areaCtrl = TextEditingController();
  final _floorsCtrl = TextEditingController(text: '1');
  ProjectType _type = ProjectType.residential;
  DateTime _startDate = DateTime.now(); // NEW — backend requires this
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _projectNameCtrl.dispose();
    _clientCtrl.dispose();
    _addressCtrl.dispose();
    _areaCtrl.dispose();
    _floorsCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _startDate = picked);
  }

  Future<void> _createProject() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _submitting = true;
      _error = null;
    });

    final result = await widget.appState.createProject(
      projectName: _projectNameCtrl.text.trim(),
      projectType: _type.label,
      clientName: _clientCtrl.text.trim(),
      siteAddress: _addressCtrl.text.trim(),
      builtUpArea: double.tryParse(_areaCtrl.text) ?? 0,
      numberOfFloors: int.tryParse(_floorsCtrl.text) ?? 1,
      startDate: _startDate,
    );

    if (!mounted) return;

    if (result.error != null) {
      setState(() {
        _submitting = false;
        _error = result.error;
      });
      return;
    }

    setState(() => _submitting = false);

    // Refresh the project list so the new project shows up immediately
    // on the Projects screen.
    widget.appState.fetchProjects();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Project created'),
        backgroundColor: Colors.green,
      ),
    );

    Navigator.pop(context, true); // true lets the caller know a project was created
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New project')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Text(
              'Project details',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 4),
            const Text(
              'These set the scope every BOQ category will calculate against.',
              style: TextStyle(color: AppColors.inkMuted, fontSize: 13),
            ),
            const SizedBox(height: 20),
            if (_error != null)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: const Color(0xFFFDEEEC),
                  border: Border.all(color: const Color(0xFFF3C6C0)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 13)),
              ),
            _Label('Project name'),
            TextFormField(
              controller: _projectNameCtrl,
              enabled: !_submitting,
              decoration: const InputDecoration(hintText: 'e.g. Reddy Residence — Phase 1'),
              validator: (v) =>
              (v == null || v.trim().isEmpty) ? 'Enter a project name' : null,
            ),
            const SizedBox(height: 16),
            _Label('Client name'),
            TextFormField(
              controller: _clientCtrl,
              enabled: !_submitting,
              decoration: const InputDecoration(hintText: 'e.g. Reddy Residences'),
              validator: (v) =>
              (v == null || v.trim().isEmpty) ? 'Enter a client name' : null,
            ),
            const SizedBox(height: 16),
            _Label('Site address'),
            TextFormField(
              controller: _addressCtrl,
              enabled: !_submitting,
              decoration: const InputDecoration(hintText: 'e.g. Kondapur, Hyderabad'),
              validator: (v) =>
              (v == null || v.trim().isEmpty) ? 'Enter a site address' : null,
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Label('Built-up area (sqft)'),
                      TextFormField(
                        controller: _areaCtrl,
                        enabled: !_submitting,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(hintText: '3200'),
                        validator: (v) => (double.tryParse(v ?? '') == null)
                            ? 'Enter a number'
                            : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Label('No. of floors'),
                      TextFormField(
                        controller: _floorsCtrl,
                        enabled: !_submitting,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(hintText: '3'),
                        validator: (v) => (int.tryParse(v ?? '') == null)
                            ? 'Enter a number'
                            : null,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _Label('Start date'),
            OutlinedButton(
              onPressed: _submitting ? null : _pickStartDate,
              style: OutlinedButton.styleFrom(alignment: Alignment.centerLeft),
              child: Text('${_startDate.year}-${_startDate.month.toString().padLeft(2, '0')}-${_startDate.day.toString().padLeft(2, '0')}'),
            ),
            const SizedBox(height: 16),
            _Label('Project type'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ProjectType.values.map((t) {
                final selected = t == _type;
                return ChoiceChip(
                  label: Text(t.label),
                  selected: selected,
                  onSelected: _submitting ? null : (_) => setState(() => _type = t),
                  selectedColor: AppColors.tealSoft,
                  labelStyle: TextStyle(
                    color: selected ? AppColors.teal : AppColors.inkMuted,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                  side: BorderSide(
                    color: selected ? AppColors.teal : AppColors.line,
                  ),
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _submitting ? null : _createProject,
                child: _submitting
                    ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
                    : const Text('Create project'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: AppColors.inkMuted,
        ),
      ),
    );
  }
}