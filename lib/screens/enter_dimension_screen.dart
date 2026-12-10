import 'package:flutter/material.dart';
import '../boq/boq_models.dart';
import '../boq/boq_state.dart';
import '../models/models.dart' hide BoqCategoryDef;
import '../theme/app_theme.dart';
import '../widgets/flow_stepper.dart';
import 'boq_viewer_screen.dart';

/// Renders dimension fields for whichever categories were selected in
/// the earlier "select categories" step — read from `boqState`, not
/// passed in as a `categories` list. All input goes straight into
/// `boqState.setDimensionValue(...)`, so there's no local controller
/// map or pseudo-rate map to keep in sync anymore.
class EnterDimensionsScreen extends StatefulWidget {
  final Project project;
  final BoqState boqState;

  const EnterDimensionsScreen({
    super.key,
    required this.project,
    required this.boqState,
  });

  @override
  State<EnterDimensionsScreen> createState() => _EnterDimensionsScreenState();
}

class _EnterDimensionsScreenState extends State<EnterDimensionsScreen> {
  bool _generating = false;

  @override
  void initState() {
    super.initState();
    // Map your Project model onto the BOQ engine's ProjectRef so the
    // saved draft carries the right project code/name.
    widget.boqState.setProject(ProjectRef(
      id: widget.project.projectCode,
      code: widget.project.projectCode,
      name: widget.project.clientName,
      areaSqft: widget.project.builtUpAreaSqft,
    ));
    widget.boqState.addListener(_refresh);
  }

  @override
  void dispose() {
    widget.boqState.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() => setState(() {});

  Future<void> _generate() async {
    setState(() => _generating = true);
    final draft = await widget.boqState.saveAsDraft();
    if (!mounted) return;
    setState(() => _generating = false);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BoqViewerScreen(
          boqState: widget.boqState,
          initialDraftId: draft.id,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.boqState;
    final categories = s.orderedSelectedCategories;

    return Scaffold(
      appBar: AppBar(title: Text(widget.project.clientName)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: FlowStepper(currentIndex: 1),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              children: [
                Text('Enter dimensions', style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 4),
                const Text(
                  'The subtotal below updates live as you type.',
                  style: TextStyle(color: AppColors.inkMuted, fontSize: 13),
                ),
                const SizedBox(height: 16),
                for (final cat in categories) _CategoryDimensionCard(boqState: s, category: cat),
                const SizedBox(height: 8),
              ],
            ),
          ),
          _TotalBar(
            total: s.liveGrandTotal,
            generating: _generating,
            onGenerate: _generate,
          ),
        ],
      ),
    );
  }
}

class _CategoryDimensionCard extends StatelessWidget {
  final BoqState boqState;
  final BoqCategoryDef category;

  const _CategoryDimensionCard({required this.boqState, required this.category});

  @override
  Widget build(BuildContext context) {
    final subtotal = boqState.resultFor(category.id).subtotal;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(category.name, style: Theme.of(context).textTheme.titleMedium)),
                  Text('₹ ${subtotal.toStringAsFixed(0)}', style: AppTheme.dataStyle.copyWith(color: AppColors.indigo)),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: category.fields.map((f) => _fieldInput(category.id, f)).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fieldInput(String categoryId, BoqFieldSpec field) {
    final currentValue = boqState.dimensionValues[categoryId]?[field.key] ?? field.defaultValue;

    if (field.type == BoqFieldType.dropdown) {
      return SizedBox(
        width: 200,
        child: DropdownButtonFormField<dynamic>(
          value: currentValue,
          decoration: InputDecoration(labelText: field.label, isDense: true),
          items: field.options!
              .map((o) => DropdownMenuItem(value: o.factor, child: Text(o.label, overflow: TextOverflow.ellipsis)))
              .toList(),
          onChanged: (val) => boqState.setDimensionValue(categoryId, field.key, val),
        ),
      );
    }

    return SizedBox(
      width: 140,
      child: TextFormField(
        initialValue: currentValue?.toString() ?? '',
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        onChanged: (val) => boqState.setDimensionValue(categoryId, field.key, double.tryParse(val) ?? 0),
        decoration: InputDecoration(
          labelText: field.unit != null ? '${field.label} (${field.unit})' : field.label,
          isDense: true,
        ),
      ),
    );
  }
}

class _TotalBar extends StatelessWidget {
  final double total;
  final bool generating;
  final VoidCallback onGenerate;

  const _TotalBar({required this.total, required this.generating, required this.onGenerate});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Live subtotal', style: TextStyle(fontSize: 11.5, color: AppColors.inkMuted)),
                  Text('₹ ${total.toStringAsFixed(0)}', style: AppTheme.dataStyle.copyWith(fontSize: 18)),
                ],
              ),
            ),
            ElevatedButton(
              onPressed: generating ? null : onGenerate,
              child: generating
                  ? const SizedBox(
                width: 18, height: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              )
                  : const Text('Generate BOQ'),
            ),
          ],
        ),
      ),
    );
  }
}