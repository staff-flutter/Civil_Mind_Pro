import 'package:flutter/material.dart';
import '../boq/boq_models.dart';
import '../boq/boq_state.dart';
import '../theme/app_theme.dart';
import '../widgets/boq_table_widgets.dart';
import 'package:file_picker/file_picker.dart';
import '../boq/boq_export.dart';

class BoqViewerScreen extends StatefulWidget {
  final BoqState boqState;
  final String? initialDraftId;
  const BoqViewerScreen({super.key, required this.boqState, this.initialDraftId});

  @override
  State<BoqViewerScreen> createState() => _BoqViewerScreenState();
}

class _BoqViewerScreenState extends State<BoqViewerScreen> {
  String? selectedDraftId;
  bool _exporting = false;


  @override
  void initState() {
    super.initState();
    widget.boqState.addListener(_refresh);
    selectedDraftId = widget.initialDraftId ??
        (widget.boqState.savedDrafts.isNotEmpty ? widget.boqState.savedDrafts.first.id : null);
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

    if (s.savedDrafts.isEmpty) {
      return RefreshIndicator(
        onRefresh: _onRefresh,
        child: LayoutBuilder(
          builder: (context, c) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: SizedBox(
              height: c.maxHeight,
              child: _emptyState(
                icon: Icons.description_outlined,
                title: 'No BOQs saved yet',
                message: 'Generate one from BOQ Generator and it will show up here.',
              ),
            ),
          ),
        ),
      );
    }

    final draft = s.savedDrafts.firstWhere(
          (d) => d.id == selectedDraftId,
      orElse: () => s.savedDrafts.first,
    );
    final isWide = MediaQuery.of(context).size.width >= 700;
    final hasItems = draft.results.isNotEmpty;

    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(isWide ? 28 : 16, isWide ? 28 : 16, isWide ? 28 : 16, 32),
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // The app bar already says "BOQ Viewer" on mobile, so only repeat it on wide screens.
                if (isWide) ...[
                  const Text('BOQ Viewer', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 14),
                ],
                if (s.savedDrafts.length > 1) ...[
                  _draftPicker(s, draft),
                  const SizedBox(height: 14),
                ],
                _heroCard(draft),
                const SizedBox(height: 14),
                _actions(s, draft, isWide),
                const SizedBox(height: 16),
                _disclaimer(),
                const SizedBox(height: 18),
                if (hasItems) ...[
                  for (final r in draft.results) boqResultTable(r, numbered: true),
                  const SizedBox(height: 4),
                  _grandTotalBar(draft),
                ] else
                  _noItems(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ───────────────────────── Hero summary ─────────────────────────

  Widget _heroCard(BoqDraft draft) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.navy, Color.lerp(AppColors.navy, Colors.black, 0.25)!],
        ),
        boxShadow: [
          BoxShadow(color: AppColors.navy.withOpacity(0.18), blurRadius: 16, offset: const Offset(0, 6)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(draft.project.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    _codeChip(draft.project.code),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _statusBadge(draft.status),
            ],
          ),
          const SizedBox(height: 22),
          Text('Grand total',
              style: TextStyle(color: Colors.white.withOpacity(0.65), fontSize: 12.5, fontWeight: FontWeight.w500)),
          const SizedBox(height: 2),
          Text(_inr(draft.grandTotal),
              style: const TextStyle(
                  color: Colors.white, fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: -0.5, height: 1.1)),
          const SizedBox(height: 18),
          Container(height: 1, color: Colors.white.withOpacity(0.14)),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _metaCell(Icons.layers_outlined, 'Version', draft.version)),
              Expanded(child: _metaCell(Icons.calendar_today_outlined, 'Generated', _formatDate(draft.generatedDate))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _codeChip(String code) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(code,
          style: TextStyle(
              color: Colors.white.withOpacity(0.85), fontSize: 11.5, fontFamily: 'monospace', letterSpacing: 0.3)),
    );
  }

  Widget _metaCell(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.white.withOpacity(0.6)),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 11.5)),
              const SizedBox(height: 1),
              Text(value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _statusBadge(BoqStatus status) {
    final isDraft = status == BoqStatus.draft;
    final color = isDraft ? const Color(0xFFFFB199) : const Color(0xFF8FE3C0);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.16),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(isDraft ? 'Draft' : 'Approved',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
        ],
      ),
    );
  }

  // ───────────────────────── Actions ─────────────────────────

  Widget _actions(BoqState s, BoqDraft draft, bool isWide) {
    final isDraft = draft.status == BoqStatus.draft;

    final primary = isDraft
        ? FilledButton.icon(
      onPressed: () => s.setDraftStatus(draft.id, BoqStatus.approved),
      icon: const Icon(Icons.check_circle_outline, size: 18),
      label: const Text('Approve BOQ'),
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.accentDark,
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    )
        : OutlinedButton.icon(
      onPressed: () => s.setDraftStatus(draft.id, BoqStatus.draft),
      icon: const Icon(Icons.undo, size: 18),
      label: const Text('Revert to draft'),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );

    final exportStyle = OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(46),
      foregroundColor: AppColors.navy,
      side: BorderSide(color: AppColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );

    final pdf = OutlinedButton.icon(
      onPressed: _exporting ? null : () => _export(draft, pdf: true),
      icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
      label: const Text('PDF'),
      style: exportStyle,
    );
    final excel = OutlinedButton.icon(
      onPressed: _exporting ? null : () => _export(draft, pdf: false),
      icon: const Icon(Icons.grid_on_outlined, size: 18),
      label: const Text('Excel'),
      style: exportStyle,
    );

    if (isWide) {
      return Row(
        children: [
          SizedBox(width: 220, child: primary),
          const SizedBox(width: 12),
          SizedBox(width: 140, child: pdf),
          const SizedBox(width: 12),
          SizedBox(width: 140, child: excel),
        ],
      );
    }
    return Column(
      children: [
        primary,
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: pdf),
          const SizedBox(width: 10),
          Expanded(child: excel),
        ]),
      ],
    );
  }

  // ───────────────────────── Content ─────────────────────────

  Widget _disclaimer() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.accentTint,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 18, color: AppColors.accentDark),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Estimate based on standard IS code formulas. Actual quantities may vary — '
                  'have a licensed civil/structural engineer verify before procurement and construction.',
              style: TextStyle(fontSize: 12, height: 1.4, color: AppColors.accentDark),
            ),
          ),
        ],
      ),
    );
  }

  Widget _noItems() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(color: AppColors.accentTint, shape: BoxShape.circle),
            child: Icon(Icons.playlist_add_outlined, color: AppColors.accentDark),
          ),
          const SizedBox(height: 14),
          const Text('No line items yet', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text(
            'This BOQ has no categories or quantities. Go back to BOQ Generator, '
                'add the elements you need, and generate again.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _grandTotalBar(BoqDraft draft) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(color: AppColors.navy, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          const Expanded(
            child: Text('Grand total (all categories)',
                style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
          ),
          Text(_inr(draft.grandTotal),
              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }

  Widget _draftPicker(BoqState s, BoqDraft current) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: current.id,
          isExpanded: true,
          icon: const Icon(Icons.expand_more),
          borderRadius: BorderRadius.circular(12),
          items: s.savedDrafts
              .map((d) => DropdownMenuItem(
            value: d.id,
            child: Text('${d.project.code} · ${d.version}',
                overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5)),
          ))
              .toList(),
          onChanged: (id) => setState(() => selectedDraftId = id),
        ),
      ),
    );
  }

  Widget _emptyState({required IconData icon, required String title, required String message}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: AppColors.textMuted),
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text(message,
                textAlign: TextAlign.center, style: TextStyle(fontSize: 13.5, color: AppColors.textMuted)),
          ],
        ),
      ),
    );
  }

  // ───────────────────────── Helpers ─────────────────────────

  void _notAvailable(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$feature isn\'t wired up yet in this prototype.')),
    );
  }

  /// Formats a number in the Indian grouping style: ₹12,34,567
  String _inr(num value) {
    final digits = value.round().abs().toString();
    String grouped;
    if (digits.length <= 3) {
      grouped = digits;
    } else {
      final last3 = digits.substring(digits.length - 3);
      var rest = digits.substring(0, digits.length - 3);
      final parts = <String>[];
      while (rest.length > 2) {
        parts.insert(0, rest.substring(rest.length - 2));
        rest = rest.substring(0, rest.length - 2);
      }
      if (rest.isNotEmpty) parts.insert(0, rest);
      grouped = '${parts.join(',')},$last3';
    }
    return '${value < 0 ? '-' : ''}₹$grouped';
  }

  String _formatDate(DateTime d) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  Future<void> _export(BoqDraft draft, {required bool pdf}) async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final bytes = pdf ? await buildBoqPdf(draft) : buildBoqExcel(draft);
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Save BOQ',
        fileName: boqFileName(draft, pdf ? 'pdf' : 'xlsx'),
        bytes: bytes, // required on Android/iOS
      );
      if (!mounted) return;
      if (path != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('${pdf ? 'PDF' : 'Excel'} saved')));
      }
    } catch (e) {
      debugPrint('export error: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Could not export the BOQ.')));
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _onRefresh() => widget.boqState.reloadDrafts();
}