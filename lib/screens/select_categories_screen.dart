import 'package:flutter/material.dart';
import '../boq/boq_state.dart';
import '../data/mock_data.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../widgets/flow_stepper.dart';
import 'enter_dimension_screen.dart';


class SelectCategoriesScreen extends StatefulWidget {
  final Project project;
  final BoqState boqState;
  const SelectCategoriesScreen({super.key, required this.project,  required this.boqState});

  @override
  State<SelectCategoriesScreen> createState() =>
      _SelectCategoriesScreenState();
}

class _SelectCategoriesScreenState extends State<SelectCategoriesScreen> {
  final Set<String> _selected = {
    'excavation',
    'pcc',
    'rccFooting',
    'rccColumn',
    'rccBeam',
    'rccSlab',
    'brickwork',
  };

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<BoqCategoryDef>>{};
    for (final c in boqCategories) {
      groups.putIfAbsent(c.moduleGroup, () => []).add(c);
    }

    return Scaffold(
      appBar: AppBar(title: Text(widget.project.clientName)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: FlowStepper(currentIndex: 0),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Select BOQ categories',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ),
                    Text(
                      '${_selected.length} / ${boqCategories.length}',
                      style: AppTheme.dataStyle.copyWith(
                        color: AppColors.teal,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Pick every work item this BOQ should cover. You can revisit this later.',
                  style: TextStyle(color: AppColors.inkMuted, fontSize: 13),
                ),
                const SizedBox(height: 16),
                ...groups.entries.map((entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.key,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.inkFaint,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...entry.value.map((c) => _CategoryTile(
                        def: c,
                        checked: _selected.contains(c.key),
                        onChanged: (v) => setState(() {
                          v == true
                              ? _selected.add(c.key)
                              : _selected.remove(c.key);
                        }),
                      )),
                    ],
                  ),
                )),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _selected.isEmpty
                      ? null
                      : () {
                    final chosen = boqCategories
                        .where((c) => _selected.contains(c.key))
                        .toList();
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => EnterDimensionsScreen(
                          project: widget.project, boqState: widget.boqState,
                          //categories: chosen,
                        ),
                      ),
                    );
                  },
                  child: Text('Continue with ${_selected.length} selected'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final BoqCategoryDef def;
  final bool checked;
  final ValueChanged<bool?> onChanged;

  const _CategoryTile({
    required this.def,
    required this.checked,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => onChanged(!checked),
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        decoration: BoxDecoration(
          color: checked ? AppColors.tealSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Checkbox(
              value: checked,
              onChanged: onChanged,
              activeColor: AppColors.teal,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Expanded(
              child: Text(
                def.label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: checked ? FontWeight.w600 : FontWeight.w400,
                  color: AppColors.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
