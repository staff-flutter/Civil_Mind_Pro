import 'package:flutter/material.dart';
import '../boq/boq_catalog.dart';
import '../boq/boq_models.dart';
import '../boq/boq_state.dart';
import '../theme/app_theme.dart';
import '../widgets/boq_table_widgets.dart';
import 'boq_viewer_screen.dart';

class BoqGeneratorScreen extends StatefulWidget {
  final BoqState boqState;
  const BoqGeneratorScreen({super.key, required this.boqState});

  @override
  State<BoqGeneratorScreen> createState() => _BoqGeneratorScreenState();
}

class _BoqGeneratorScreenState extends State<BoqGeneratorScreen> {
  @override
  void initState() {
    super.initState();
    widget.boqState.addListener(_refresh);
  }

  @override
  void dispose() {
    widget.boqState.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final s = widget.boqState;
    if (!s.booted) return const Center(child: CircularProgressIndicator());

    final project = s.selectedProject;
    final isWide = MediaQuery.of(context).size.width >= 700;

    // Title and project label share a line only when there's room for both.
    final header = isWide
        ? Row(
      children: [
        const Expanded(
            child: Text('BOQ Generator',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600))),
        if (project != null)
          Flexible(
            child: Text(project.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
                style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textMuted,
                    fontFamily: 'monospace')),
          ),
      ],
    )
        : Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('BOQ Generator',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
        if (project != null) ...[
          const SizedBox(height: 4),
          Text(project.label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textMuted,
                  fontFamily: 'monospace')),
        ],
      ],
    );

    return SingleChildScrollView(
      padding: EdgeInsets.all(isWide ? 28 : 16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header,
            const SizedBox(height: 18),
            _StepIndicator(step: s.step),
            const SizedBox(height: 22),
            if (s.step == 0) _CategoriesStep(s: s),
            if (s.step == 1) _DimensionsStep(s: s),
            if (s.step == 2) _ReviewStep(s: s),
            if (s.step == 3) _SavedStep(s: s),
          ],
        ),
      ),
    );
  }
}

class _StepIndicator extends StatelessWidget {
  final int step;
  const _StepIndicator({required this.step});

  static const _labels = ['Select categories', 'Enter dimensions', 'Review BOQ', 'Save'];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      // Four labelled steps with connectors need roughly 640px. Below that,
      // show the current step plus a plain progress bar.
      if (c.maxWidth < 640) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _dot(step),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(_labels[step],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text)),
                ),
                Text('Step ${step + 1} of ${_labels.length}',
                    style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: (step + 1) / _labels.length,
                minHeight: 4,
                backgroundColor: AppColors.border,
                valueColor: const AlwaysStoppedAnimation<Color>(AppColors.accentDark),
              ),
            ),
          ],
        );
      }

      return Row(
        children: [
          for (int i = 0; i < _labels.length; i++) ...[
            _dot(i),
            const SizedBox(width: 8),
            Text(_labels[i],
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: i == step ? FontWeight.w700 : FontWeight.w500,
                  color: i == step ? AppColors.text : AppColors.textMuted,
                )),
            if (i != _labels.length - 1) ...[
              const SizedBox(width: 10),
              Expanded(child: Container(height: 1, color: AppColors.border)),
              const SizedBox(width: 10),
            ],
          ],
        ],
      );
    });
  }

  Widget _dot(int i) {
    final active = i <= step;
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: active ? AppColors.accentDark : Colors.transparent,
        border: Border.all(color: active ? AppColors.accentDark : AppColors.border, width: 1.4),
        shape: BoxShape.circle,
      ),
      child: Text('${i + 1}',
          style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: active ? Colors.white : AppColors.textMuted)),
    );
  }
}

// ---------------- STEP 0: categories ----------------

class _CategoriesStep extends StatelessWidget {
  final BoqState s;
  const _CategoriesStep({required this.s});

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 900;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        boqSectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Project selection',
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
              const SizedBox(height: 16),
              isWide
                  ? Row(
                children: [
                  Expanded(child: _projectDropdown()),
                  const SizedBox(width: 16),
                  Expanded(child: _versionField()),
                ],
              )
                  : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [_projectDropdown(), const SizedBox(height: 14), _versionField()],
              ),
            ],
          ),
        ),
        boqSectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Title and the two text buttons wrap instead of overflowing.
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  const Text('Select calculation categories',
                      style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton(onPressed: s.selectAllP1, child: const Text('Select all P1')),
                      TextButton(onPressed: s.clearSelection, child: const Text('Clear')),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: isWide ? 3 : 1,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: isWide ? 3.4 : 4.6,
                children: BoqCatalog.categories.map((c) => _categoryCard(c)).toList(),
              ),
              const SizedBox(height: 20),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton(
                  onPressed: s.selectedCategoryIds.isEmpty ? null : s.nextStep,
                  child: const Text('Next: Enter dimensions →'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _projectDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label('SELECT PROJECT'),
        DropdownButtonFormField<ProjectRef>(
          value: s.selectedProject,
          isExpanded: true, // long "CODE — name" labels stay inside the field
          items: s.projects
              .map((p) => DropdownMenuItem(
            value: p,
            child: Text('${p.code} — ${p.name}',
                maxLines: 1, overflow: TextOverflow.ellipsis),
          ))
              .toList(),
          onChanged: (p) {
            if (p != null) s.setProject(p);
          },
        ),
      ],
    );
  }

  Widget _versionField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label('BOQ VERSION'),
        TextFormField(
          initialValue: s.boqVersion,
          onChanged: s.setVersion,
        ),
      ],
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(text,
        style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
            color: AppColors.textMuted)),
  );

  Widget _categoryCard(BoqCategoryDef c) {
    final selected = s.selectedCategoryIds.contains(c.id);
    return InkWell(
      onTap: () => s.toggleCategory(c.id),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.accentTint : Colors.white,
          border: Border.all(color: selected ? const Color(0xFFBFDACE) : AppColors.border),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(selected ? Icons.check_box : Icons.check_box_outline_blank,
                size: 19, color: selected ? AppColors.accentDark : AppColors.textMuted),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(c.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  Text('${c.isCode} · ${c.priority == BoqPriority.p1 ? 'P1' : 'P2'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------- STEP 1: dimensions ----------------

class _DimensionsStep extends StatelessWidget {
  final BoqState s;
  const _DimensionsStep({required this.s});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final cat in s.orderedSelectedCategories) _categoryDimensionCard(cat),
        Row(
          children: [
            OutlinedButton(onPressed: s.previousStep, child: const Text('← Back')),
            const Spacer(),
            ElevatedButton(onPressed: s.nextStep, child: const Text('Next: Review BOQ →')),
          ],
        ),
      ],
    );
  }

  Widget _categoryDimensionCard(BoqCategoryDef cat) {
    final subtotal = s.resultFor(cat.id).subtotal;
    return boqSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(cat.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
              ),
              const SizedBox(width: 10),
              Text('₹${subtotal.toStringAsFixed(0)}',
                  style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.accentDark)),
            ],
          ),
          const SizedBox(height: 14),
          for (final field in cat.fields) _fieldRow(cat.id, field),
        ],
      ),
    );
  }

  Widget _fieldRow(String categoryId, BoqFieldSpec field) {
    final currentValue = s.dimensionValues[categoryId]?[field.key] ?? field.defaultValue;

    Widget input() => field.type == BoqFieldType.number
        ? TextFormField(
      initialValue: currentValue?.toString() ?? '',
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (val) =>
          s.setDimensionValue(categoryId, field.key, double.tryParse(val) ?? 0),
    )
        : DropdownButtonFormField<dynamic>(
      value: currentValue,
      isExpanded: true,
      items: field.options!
          .map((o) => DropdownMenuItem(
        value: o.factor,
        child: Text(o.label, maxLines: 1, overflow: TextOverflow.ellipsis),
      ))
          .toList(),
      onChanged: (val) => s.setDimensionValue(categoryId, field.key, val),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: LayoutBuilder(builder: (context, c) {
        // Label beside the input needs ~420px; below that, stack them.
        if (c.maxWidth < 420) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                field.unit == null ? field.label : '${field.label} (${field.unit})',
                style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted),
              ),
              const SizedBox(height: 6),
              input(),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 160,
              child: Text(field.label,
                  style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted)),
            ),
            Expanded(child: input()),
            if (field.unit != null) ...[
              const SizedBox(width: 8),
              SizedBox(
                width: 44,
                child: Text(field.unit!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
              ),
            ],
          ],
        );
      }),
    );
  }
}

// ---------------- STEP 2: review ----------------

class _ReviewStep extends StatelessWidget {
  final BoqState s;
  const _ReviewStep({required this.s});

  @override
  Widget build(BuildContext context) {
    final results = s.liveResults;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
              color: AppColors.accentTint, borderRadius: BorderRadius.circular(8)),
          child: const Text(
            'All quantities are calculated using IS code formulas. Verify with a licensed civil engineer before procurement.',
            style: TextStyle(fontSize: 12.5, color: AppColors.accentDark),
          ),
        ),
        for (final r in results) boqResultTable(r, numbered: false),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          margin: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(color: AppColors.navy, borderRadius: BorderRadius.circular(10)),
          child: Row(
            children: [
              const Expanded(
                child: Text('Grand Total',
                    style: TextStyle(
                        color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.w600)),
              ),
              const SizedBox(width: 10),
              Text('₹${s.liveGrandTotal.toStringAsFixed(0)}',
                  style: const TextStyle(
                      color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            OutlinedButton(onPressed: s.previousStep, child: const Text('← Back')),
            const Spacer(),
            ElevatedButton(
              onPressed: () => s.saveAsDraft(),
              child: const Text('Save as Draft BOQ'),
            ),
          ],
        ),
      ],
    );
  }
}

// ---------------- STEP 3: saved confirmation ----------------

class _SavedStep extends StatelessWidget {
  final BoqState s;
  const _SavedStep({required this.s});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 8),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(color: AppColors.accentTint, shape: BoxShape.circle),
            child: const Icon(Icons.check, color: AppColors.accentDark, size: 30),
          ),
          const SizedBox(height: 18),
          const Text('BOQ saved as draft',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          const Text('Your BOQ has been generated and saved. A manager can review and approve it.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
          const SizedBox(height: 24),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: [
              OutlinedButton(onPressed: s.resetWizard, child: const Text('← New BOQ')),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => Scaffold(
                        appBar: AppBar(
                            backgroundColor: AppColors.navy,
                            foregroundColor: Colors.white,
                            title: const Text('BOQ Viewer')),
                        body: BoqViewerScreen(boqState: s, initialDraftId: s.lastSavedDraft?.id),
                      ),
                    ),
                  );
                },
                child: const Text('View BOQ →'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}