import 'package:flutter/material.dart';
import '../app_state.dart';

import '../theme/app_theme.dart';
import '../user_role.dart';

class SopPage extends StatefulWidget {
  final AppState appState;
  const SopPage({super.key, required this.appState});

  @override
  State<SopPage> createState() => _SopPageState();
}

class _SopPageState extends State<SopPage> {
  String? openId = 's1';

  @override
  Widget build(BuildContext context) {
    final categories = widget.appState.sopCategories;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('SOP Checklists', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            const Text(
              'Standard procedures your team runs on every project',
              style: TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
            const SizedBox(height: 20),
            for (final cat in categories) ...[
              _sopCard(cat),
              const SizedBox(height: 14),
            ],
          ],
        ),
      ),
    );
  }

  Widget _sopCard(SopCategory cat) {
    final open = openId == cat.id;
    final pct = (cat.progress * 100).round();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => openId = open ? null : cat.id),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(cat.title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(cat.subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                    ],
                  ),
                ),
                SizedBox(
                  width: 130,
                  child: Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: cat.progress,
                            minHeight: 6,
                            backgroundColor: const Color(0xFFEDF0F3),
                            valueColor: const AlwaysStoppedAnimation(AppColors.accent),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 32,
                        child: Text(
                          '$pct%',
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.accentDark,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                AnimatedRotation(
                  turns: open ? 0.25 : 0,
                  duration: const Duration(milliseconds: 150),
                  child: const Icon(Icons.chevron_right, size: 18, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          if (open) ...[
            const SizedBox(height: 14),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 12),
            for (final item in cat.items) _sopItemRow(cat.id, item),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => widget.appState.resetSopCategory(cat.id),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textMuted,
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 0),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Reset checklist', style: TextStyle(fontSize: 11.5, decoration: TextDecoration.underline)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _sopItemRow(String categoryId, SopItem item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Checkbox(
            value: item.checked,
            activeColor: AppColors.accent,
            visualDensity: VisualDensity.compact,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            onChanged: (v) => widget.appState.toggleSopItem(categoryId, item.id, v ?? false),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                item.text,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.4,
                  color: item.checked ? AppColors.textMuted : AppColors.text,
                  decoration: item.checked ? TextDecoration.lineThrough : TextDecoration.none,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
