// labour_ledger_screen.dart
//
// Labour Ledger — every number and label on this page comes from the server
// (labour categories + labour items), via AppState.
//
// Tabs: Rates, Calculator.
// Contractors, History and Compliance were removed because the backend has
// no endpoints for them yet.

import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../app_state.dart';
import '../models/labour_models.dart';

// ═════════════════════════ Tokens ═════════════════════════
class _C {
  static const navy = AppColors.navy;
  static const teal = AppColors.teal;
  static const tealSoft = AppColors.tealSoft;
  static const green = AppColors.green;
  static const amber = AppColors.amber;
  static const muted = AppColors.inkMuted;
  static const faint = AppColors.inkFaint;
  static const line = AppColors.line;
  static const text = Color(0xFF17233A);
  static const surface2 = Color(0xFFF7F9FC);
  static const violet = Color(0xFF6C5BC0);
  static const red = Color(0xFFDC2626);
}

BoxDecoration _card() => BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.circular(14),
  border: Border.all(color: _C.line),
);

/// 12500 → ₹12,500 · 192355 → ₹1,92,355 (Indian grouping)
String formatRupees(num amount) {
  final value = amount.round();
  final neg = value < 0;
  final s = value.abs().toString();
  String out;
  if (s.length <= 3) {
    out = s;
  } else {
    final last3 = s.substring(s.length - 3);
    final rest = s.substring(0, s.length - 3);
    final b = StringBuffer();
    for (int i = 0; i < rest.length; i++) {
      final posFromEnd = rest.length - i;
      b.write(rest[i]);
      if (posFromEnd > 1 && posFromEnd % 2 == 1) b.write(',');
    }
    out = '$b,$last3';
  }
  return '${neg ? '-' : ''}₹$out';
}

String _fmtDate(DateTime d) {
  const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${d.day} ${m[d.month - 1]} ${d.year}';
}

String _numText(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();

Color _skillColor(String level) {
  switch (level) {
    case 'Highly Skilled':
      return _C.violet;
    case 'Skilled':
      return _C.teal;
    default:
      return _C.amber;
  }
}

// ═════════════════════════ Screen ═════════════════════════

class LabourLedgerScreen extends StatefulWidget {
  final AppState appState;
  const LabourLedgerScreen({super.key, required this.appState});

  @override
  State<LabourLedgerScreen> createState() => _LabourLedgerScreenState();
}

const _tabs = ['Rates', 'Calculator'];
const _dotPalette = [
  Color(0xFFC0432B), Color(0xFF8A8F98), Color(0xFF5C6773), Color(0xFF2F6FED),
  _C.amber, Color(0xFFD64A8A), Color(0xFF2F9E8F), Color(0xFFE0A800), _C.violet,
];

class _LabourLedgerScreenState extends State<LabourLedgerScreen> {
  int _tab = 0;
  String _category = 'All'; // category NAME or 'All'
  String _query = '';

  AppState get appState => widget.appState;

  Future<void> _onRefresh() async {
    await Future.wait([
      appState.fetchLabourCategories(),
      appState.fetchLabourItems(),
    ]);
  }
  @override
  void initState() {
    super.initState();
    appState.fetchLabourCategories();
    appState.fetchLabourItems();
  }

  String _catName(String id) {
    final m = appState.labourCategories.where((c) => c.id == id);
    return m.isNotEmpty ? m.first.name : '—';
  }

  List<LabourItem> _filtered(List<LabourItem> all) {
    final q = _query.trim().toLowerCase();
    return all.where((r) {
      final cat = _catName(r.categoryId);
      final okCat = _category == 'All' || cat == _category;
      final okQuery = q.isEmpty || r.name.toLowerCase().contains(q) || cat.toLowerCase().contains(q);
      return okCat && okQuery;
    }).toList();
  }

  void _openAddRate({LabourItem? existing}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => AddLabourRateSheet(appState: appState, existing: existing),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appState,
      builder: (context, _) {
        final rates = appState.labourItems;
        final avg = rates.isEmpty
            ? '—'
            : formatRupees(rates.fold<double>(0, (s, r) => s + r.dailyRate) / rates.length);

        return Scaffold(
          backgroundColor: Colors.transparent,
          floatingActionButton: _tab == 0
              ? FloatingActionButton.extended(
            onPressed: () => _openAddRate(),
            backgroundColor: _C.teal,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add),
            label: const Text('Add rate'),
          )
              : null,
          body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: RefreshIndicator(
                onRefresh: _onRefresh,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Labour ledger',
                                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: _C.navy)),
                            const SizedBox(height: 2),
                            const Text('Daily wage rates', style: TextStyle(fontSize: 13, color: _C.muted)),
                            const SizedBox(height: 16),
                            _Hero(avgWage: avg, trades: rates.length, categories: appState.labourCategories.length),
                            const SizedBox(height: 20),
                            _tabPills(),
                            const SizedBox(height: 16),
                          ],
                        ),
                      ),
                    ),
                    ..._tabSlivers(rates),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _tabPills() {
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (var i = 0; i < _tabs.length; i++)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _Chip(label: _tabs[i], selected: _tab == i, onTap: () => setState(() => _tab = i)),
            ),
        ],
      ),
    );
  }

  List<Widget> _tabSlivers(List<LabourItem> rates) {
    if (_tab == 1) {
      return [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          sliver: SliverToBoxAdapter(
            child: rates.isEmpty
                ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text('Add labour rates first to use the calculator',
                    style: TextStyle(fontWeight: FontWeight.w700, color: _C.muted)),
              ),
            )
                : CostCalculatorTab(rates: rates, categoryName: _catName),
          ),
        ),
      ];
    }

    final list = _filtered(rates);
    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverToBoxAdapter(child: _rateControls(list.length, rates.length)),
      ),
      if (appState.labourError != null)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Text(appState.labourError!, style: const TextStyle(color: _C.red, fontSize: 12.5)),
          ),
        ),
      if (appState.isLoadingLabour && rates.isEmpty)
        const SliverToBoxAdapter(
          child: Padding(padding: EdgeInsets.symmetric(vertical: 40), child: Center(child: CircularProgressIndicator())),
        )
      else if (rates.isEmpty)
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: Text('No labour rates yet — tap "Add rate"', style: TextStyle(color: _C.muted))),
          ),
        )
      else if (list.isEmpty)
          SliverToBoxAdapter(
            child: _EmptyState(
              message: 'No trades match your search',
              onClear: () => setState(() {
                _query = '';
                _category = 'All';
              }),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                sliver: SliverList.separated(
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) => _RateCard(
                  rate: list[i],
                  category: _catName(list[i].categoryId),
                  onEdit: () => _openAddRate(existing: list[i]),
                ),
              ),

          ),
    ];
  }

  Widget _rateControls(int shown, int total) {
    final cats = appState.labourCategories;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SearchField(hint: 'Search trade or category', value: _query, onChanged: (v) => setState(() => _query = v)),
        const SizedBox(height: 12),
        SizedBox(
          height: 36,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _Chip(label: 'All', small: true, selected: _category == 'All', onTap: () => setState(() => _category = 'All')),
              for (var i = 0; i < cats.length; i++) ...[
                const SizedBox(width: 8),
                _Chip(
                  label: cats[i].name,
                  dot: _dotPalette[i % _dotPalette.length],
                  small: true,
                  selected: _category == cats[i].name,
                  onTap: () => setState(() => _category = cats[i].name),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text('Showing $shown of $total trades', style: const TextStyle(fontSize: 12.5, color: _C.muted)),
        const SizedBox(height: 10),
      ],
    );
  }
}

// ═════════════════════════ Header widgets ═════════════════════════

class _Hero extends StatelessWidget {
  const _Hero({required this.avgWage, required this.trades, required this.categories});
  final String avgWage;
  final int trades, categories;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_C.navy, _C.teal],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Average daily rate',
              style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(avgWage,
                  style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w800, height: 1.1)),
              const SizedBox(width: 8),
              const Padding(
                padding: EdgeInsets.only(bottom: 6),
                child: Text('across all trades', style: TextStyle(color: Colors.white70, fontSize: 12.5)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                _HeroStat('$trades', 'Trades'),
                Container(width: 1, height: 28, color: Colors.white24),
                _HeroStat('$categories', 'Categories'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat(this.value, this.label);
  final String value, label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ],
      ),
    );
  }
}

// ═════════════════════════ Shared widgets ═════════════════════════

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.small = false,
    this.dot,
  });
  final String label;
  final bool selected;
  final bool small;
  final Color? dot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final on = small ? _C.teal : _C.navy;
    return ChoiceChip(
      avatar: dot == null
          ? null
          : Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: selected ? Colors.white : dot, shape: BoxShape.circle),
      ),
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      selectedColor: on,
      backgroundColor: Colors.white,
      side: BorderSide(color: selected ? on : _C.line),
      visualDensity: small ? VisualDensity.compact : VisualDensity.standard,
      labelStyle: TextStyle(
        fontSize: small ? 12 : 12.5,
        fontWeight: FontWeight.w700,
        color: selected ? Colors.white : _C.muted,
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.label, {required this.fg, required this.bg});
  final String label;
  final Color fg, bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: fg)),
    );
  }
}

OutlineInputBorder _border(Color c, [double w = 1]) => OutlineInputBorder(
  borderRadius: BorderRadius.circular(12),
  borderSide: BorderSide(color: c, width: w),
);

class _SearchField extends StatefulWidget {
  const _SearchField({required this.hint, required this.value, required this.onChanged});
  final String hint;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  late final TextEditingController _ctl = TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(covariant _SearchField old) {
    super.didUpdateWidget(old);
    if (widget.value != _ctl.text) {
      _ctl.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _ctl,
      onChanged: widget.onChanged,
      style: const TextStyle(fontSize: 14),
      decoration: InputDecoration(
        isDense: true,
        hintText: widget.hint,
        hintStyle: const TextStyle(fontSize: 14, color: _C.faint),
        prefixIcon: const Icon(Icons.search, size: 20, color: _C.faint),
        suffixIcon: widget.value.isEmpty
            ? null
            : IconButton(icon: const Icon(Icons.close, size: 18), onPressed: () => widget.onChanged('')),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        border: _border(_C.line),
        enabledBorder: _border(_C.line),
        focusedBorder: _border(_C.teal, 1.5),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.icon});
  final String title;
  final Widget child;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 19, color: _C.teal),
                const SizedBox(width: 8),
              ],
              Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: _C.navy)),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    this.controller,
    this.hint,
    this.helper,
    this.prefix,
    this.suffix,
    this.keyboardType = TextInputType.text,
    this.onChanged,
  });
  final String label;
  final String? hint, helper, prefix, suffix;
  final TextEditingController? controller;
  final TextInputType keyboardType;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: _C.muted)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          onChanged: onChanged,
          style: const TextStyle(fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(fontSize: 14, color: _C.faint),
            prefixText: prefix,
            suffixText: suffix,
            isDense: true,
            filled: true,
            fillColor: _C.surface2,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
            border: _border(_C.line),
            enabledBorder: _border(_C.line),
            focusedBorder: _border(_C.teal, 1.5),
          ),
        ),
        if (helper != null) ...[
          const SizedBox(height: 4),
          Text(helper!, style: const TextStyle(fontSize: 11.5, color: _C.muted, height: 1.3)),
        ],
      ],
    );
  }
}

/// [options] maps value → label.
class _Dropdown extends StatelessWidget {
  const _Dropdown({required this.value, required this.options, required this.onChanged, this.label});
  final String? label;
  final String value;
  final Map<String, String> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final safe = options.containsKey(value) ? value : options.keys.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(label!, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: _C.muted)),
          const SizedBox(height: 6),
        ],
        Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: _C.surface2,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _C.line),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: safe,
              isExpanded: true,
              isDense: true,
              icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
              style: const TextStyle(fontSize: 14, color: _C.text),
              items: [
                for (final e in options.entries)
                  DropdownMenuItem(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => v == null ? null : onChanged(v),
            ),
          ),
        ),
      ],
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton(this.label, {required this.onPressed});
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: _C.teal,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.message, required this.onClear});
  final String message;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          const Icon(Icons.search_off_rounded, size: 44, color: _C.faint),
          const SizedBox(height: 10),
          Text(message, style: const TextStyle(fontWeight: FontWeight.w700, color: _C.muted)),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: onClear, child: const Text('Clear filters')),
        ],
      ),
    );
  }
}

// ═════════════════════════ Rates tab ═════════════════════════

class _RateCard extends StatelessWidget {
  const _RateCard({required this.rate, required this.category, required this.onEdit});
  final LabourItem rate;
  final String category;
  final VoidCallback onEdit;

  Widget _stat(String label, String value, {bool big = false}) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11.5, color: _C.muted)),
        const SizedBox(height: 2),
        Text(value,
            style: TextStyle(
                fontSize: big ? 22 : 14.5, fontWeight: FontWeight.w800, color: big ? _C.teal : _C.text)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final r = rate;
    final color = _skillColor(r.skillLevel);
    final changeColor = r.changePct < 0 ? _C.red : _C.green;
    return _StripCard(
      color: color,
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
                    Text(r.name,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _C.navy, height: 1.25)),
                    const SizedBox(height: 2),
                    Text(category, style: const TextStyle(fontSize: 12, color: _C.faint)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (r.skillLevel.isNotEmpty) _Pill(r.skillLevel, fg: color, bg: color.withValues(alpha: 0.12)),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: _C.surface2, borderRadius: BorderRadius.circular(10)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _stat('Daily rate', formatRupees(r.dailyRate), big: true),
                _stat('Half-day', formatRupees(r.halfDayRate)),
                _stat('OT / hr', formatRupees(r.otPerHour)),
              ],
            ),
          ),
          if (r.notes != null && r.notes!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(r.notes!, style: const TextStyle(fontSize: 12, color: _C.muted, height: 1.35)),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              if (r.changePct != 0) ...[
                Icon(r.changePct > 0 ? Icons.arrow_upward : Icons.arrow_downward, size: 14, color: changeColor),
                const SizedBox(width: 2),
                Text('${r.changePct > 0 ? '+' : ''}${r.changePct.toStringAsFixed(1)}%',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: changeColor)),
              ],
              const Spacer(),
              if (r.lastUpdated != null)
                Text('Updated ${_fmtDate(r.lastUpdated!)}', style: const TextStyle(fontSize: 11.5, color: _C.faint)),
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 18),
                color: _C.muted,
                visualDensity: VisualDensity.compact,
                tooltip: 'Edit rate',
                onPressed: onEdit,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Card with a coloured strip on the left edge.
class _StripCard extends StatelessWidget {
  const _StripCard({required this.color, required this.child});
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: _card(),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 5,
              decoration: BoxDecoration(
                color: color,
                borderRadius: const BorderRadius.horizontal(left: Radius.circular(14)),
              ),
            ),
            Expanded(child: Padding(padding: const EdgeInsets.all(14), child: child)),
          ],
        ),
      ),
    );
  }
}

// ═════════════════════════ Calculator tab ═════════════════════════

class CostCalculatorTab extends StatefulWidget {
  final List<LabourItem> rates;
  final String Function(String categoryId) categoryName;
  const CostCalculatorTab({super.key, required this.rates, required this.categoryName});

  @override
  State<CostCalculatorTab> createState() => _CostCalculatorTabState();
}

class _CostCalculatorTabState extends State<CostCalculatorTab> {
  late String _itemId = widget.rates.first.id;
  final _workersCtrl = TextEditingController();
  final _daysCtrl = TextEditingController();
  final _otCtrl = TextEditingController();
  final _marginCtrl = TextEditingController();
  final _esiCtrl = TextEditingController();
  final _pfCtrl = TextEditingController();

  @override
  void dispose() {
    _workersCtrl.dispose();
    _daysCtrl.dispose();
    _otCtrl.dispose();
    _marginCtrl.dispose();
    _esiCtrl.dispose();
    _pfCtrl.dispose();
    super.dispose();
  }

  void _refresh([String? _]) => setState(() {});

  @override
  Widget build(BuildContext context) {
    final rate = widget.rates.firstWhere((r) => r.id == _itemId, orElse: () => widget.rates.first);
    final options = {
      for (final r in widget.rates) r.id: '${r.name} · ${widget.categoryName(r.categoryId)}',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Section(
          title: 'Labour cost estimator',
          icon: Icons.calculate_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Dropdown(
                label: 'Trade / role',
                value: _itemId,
                options: options,
                onChanged: (v) => setState(() => _itemId = v),
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _Field(
                        label: 'Workers',
                        controller: _workersCtrl,
                        hint: '0',
                        keyboardType: TextInputType.number,
                        onChanged: _refresh),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _Field(
                        label: 'Days',
                        controller: _daysCtrl,
                        hint: '0',
                        keyboardType: TextInputType.number,
                        onChanged: _refresh),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _Field(
                label: 'Overtime hrs / day (per worker)',
                controller: _otCtrl,
                hint: '0',
                keyboardType: TextInputType.number,
                onChanged: _refresh,
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _Field(
                        label: 'Margin',
                        controller: _marginCtrl,
                        hint: '0',
                        suffix: '%',
                        keyboardType: TextInputType.number,
                        onChanged: _refresh),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _Field(
                        label: 'ESI',
                        controller: _esiCtrl,
                        hint: '0',
                        suffix: '%',
                        keyboardType: TextInputType.number,
                        onChanged: _refresh),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _Field(
                        label: 'PF',
                        controller: _pfCtrl,
                        hint: '0',
                        suffix: '%',
                        keyboardType: TextInputType.number,
                        onChanged: _refresh),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _CostBreakdown(
          rate: rate,
          workers: int.tryParse(_workersCtrl.text) ?? 0,
          days: int.tryParse(_daysCtrl.text) ?? 0,
          otHours: double.tryParse(_otCtrl.text) ?? 0,
          marginPct: double.tryParse(_marginCtrl.text) ?? 0,
          esiPct: double.tryParse(_esiCtrl.text) ?? 0,
          pfPct: double.tryParse(_pfCtrl.text) ?? 0,
        ),
      ],
    );
  }
}

class _CostBreakdown extends StatelessWidget {
  const _CostBreakdown({
    required this.rate,
    required this.workers,
    required this.days,
    required this.otHours,
    required this.marginPct,
    required this.esiPct,
    required this.pfPct,
  });
  final LabourItem rate;
  final int workers, days;
  final double otHours, marginPct, esiPct, pfPct;

  String _pct(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  Widget _line(String label, double value) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: Colors.white70)),
        Text(formatRupees(value),
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final head = (workers * days).toDouble();
    final base = rate.dailyRate * head;
    final ot = rate.otPerHour * otHours * head;
    final wages = base + ot;
    final esi = wages * esiPct / 100;
    final pf = wages * pfPct / 100;
    final margin = wages * marginPct / 100;
    final total = wages + esi + pf + margin;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_C.navy, _C.teal],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Estimated cost · ${rate.name}',
              style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(formatRupees(total),
              style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text('$workers workers × $days days', style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                _line('Base wages', base),
                if (otHours > 0) _line('Overtime', ot),
                if (esiPct > 0) _line('ESI (${_pct(esiPct)}%)', esi),
                if (pfPct > 0) _line('PF (${_pct(pfPct)}%)', pf),
                if (marginPct > 0) _line('Margin (${_pct(marginPct)}%)', margin),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════ Add / edit rate sheet ═════════════════════════

class AddLabourRateSheet extends StatefulWidget {
  final AppState appState;
  final LabourItem? existing;
  const AddLabourRateSheet({super.key, required this.appState, this.existing});

  @override
  State<AddLabourRateSheet> createState() => _AddLabourRateSheetState();
}

class _AddLabourRateSheetState extends State<AddLabourRateSheet> {
  // Must match the backend's ISkillLevel enum exactly.
  static const _skills = ['Highly Skilled', 'Skilled', 'Semi-Skilled'];

  late String _category;
  late String _skillLevel;
  late final TextEditingController _tradeCtrl;
  late final TextEditingController _dailyCtrl;
  late final TextEditingController _halfCtrl;
  late final TextEditingController _otCtrl;
  late final TextEditingController _notesCtrl;
  bool _saving = false;
  String? _error;

  List<LabourCategory> get _cats => widget.appState.labourCategories;
  bool get _editing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _tradeCtrl = TextEditingController(text: e?.name ?? '');
    _dailyCtrl = TextEditingController(text: e == null ? '' : _numText(e.dailyRate));
    _halfCtrl = TextEditingController(text: e == null ? '' : _numText(e.halfDayRate));
    _otCtrl = TextEditingController(text: e == null ? '' : _numText(e.otPerHour));
    _notesCtrl = TextEditingController(text: e?.notes ?? '');
    _skillLevel = _skills.contains(e?.skillLevel) ? e!.skillLevel : _skills.first;
    final match = _cats.where((c) => c.id == e?.categoryId);
    _category = match.isNotEmpty ? match.first.name : (_cats.isNotEmpty ? _cats.first.name : '');
  }

  @override
  void dispose() {
    _tradeCtrl.dispose();
    _dailyCtrl.dispose();
    _halfCtrl.dispose();
    _otCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final matches = _cats.where((c) => c.name == _category);
    final daily = double.tryParse(_dailyCtrl.text) ?? 0;
    final half = double.tryParse(_halfCtrl.text) ?? 0;
    final ot = double.tryParse(_otCtrl.text) ?? 0;
    if (_tradeCtrl.text.trim().isEmpty || daily <= 0 || half <= 0 || ot <= 0 || matches.isEmpty) {
      setState(() => _error = 'Category, trade name, daily rate, half-day rate and OT / hr are required.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final app = widget.appState;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final notes = _notesCtrl.text.trim();
    final err = _editing
        ? await app.updateLabourItem(widget.existing!.id,
        categoryId: matches.first.id,
        name: _tradeCtrl.text.trim(),
        skillLevel: _skillLevel,
        dailyRate: daily,
        halfDayRate: half,
        otPerHour: ot,
        notes: notes)
        : await app.createLabourItem(
        categoryId: matches.first.id,
        name: _tradeCtrl.text.trim(),
        skillLevel: _skillLevel,
        dailyRate: daily,
        halfDayRate: half,
        otPerHour: ot,
        notes: notes);
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _saving = false;
        _error = err;
      });
      return;
    }
    Navigator.pop(context);
    messenger?.showSnackBar(SnackBar(content: Text(_editing ? 'Rate updated' : 'Rate saved')));
  }

  Future<void> _deactivate() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Deactivate rate?'),
        content: Text('"${widget.existing!.name}" will move to Inactive.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Deactivate')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _saving = true);
    final err = await widget.appState.softDeleteLabourItem(widget.existing!.id);
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _saving = false;
        _error = err;
      });
      return;
    }
    Navigator.pop(context);
  }

  Future<void> _newCategory() async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('New labour category'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'e.g. Masonry & Brickwork'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, ctrl.text.trim()), child: const Text('Create')),
        ],
      ),
    );
    ctrl.dispose();
    if (name == null || name.isEmpty) return;
    final err = await widget.appState.createLabourCategory(name);
    if (!mounted) return;
    setState(() {
      if (err != null) {
        _error = err;
      } else {
        _category = name;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: _C.line, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(_editing ? 'Edit labour rate' : 'Add labour rate',
                      style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: _C.navy)),
                ),
                IconButton(icon: const Icon(Icons.close), onPressed: _saving ? null : () => Navigator.pop(context)),
              ],
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(_error!, style: const TextStyle(color: _C.red, fontSize: 13)),
              ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: _cats.isEmpty
                      ? const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text('No labour categories yet — tap New',
                        style: TextStyle(color: _C.amber, fontSize: 12.5)),
                  )
                      : _Dropdown(
                    label: 'Work category',
                    value: _category,
                    options: {for (final c in _cats) c.name: c.name},
                    onChanged: (v) => setState(() => _category = v),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: _saving ? null : _newCategory,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('New'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _Field(label: 'Trade / role name', controller: _tradeCtrl, hint: 'e.g. Head Mason, Steel Fixer'),
            const SizedBox(height: 14),
            _Dropdown(
              label: 'Skill level',
              value: _skillLevel,
              options: {for (final s in _skills) s: s},
              onChanged: (v) => setState(() => _skillLevel = v),
            ),
            const SizedBox(height: 14),
            _Field(
              label: 'Daily rate',
              controller: _dailyCtrl,
              prefix: '₹ ',
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _Field(
                      label: 'Half-day rate',
                      controller: _halfCtrl,
                      prefix: '₹ ',
                      keyboardType: TextInputType.number),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _Field(
                      label: 'OT / hr',
                      controller: _otCtrl,
                      prefix: '₹ ',
                      keyboardType: TextInputType.number),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _Field(label: 'Notes / source (optional)', controller: _notesCtrl),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _C.text,
                      side: const BorderSide(color: _C.line),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: _PrimaryButton(_saving ? 'Saving…' : (_editing ? 'Update rate' : 'Save rate'),
                      onPressed: _saving ? () {} : _submit),
                ),
              ],
            ),
            if (_editing) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: _saving ? null : _deactivate,
                  style: TextButton.styleFrom(foregroundColor: _C.red),
                  child: const Text('Deactivate rate'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}