import 'package:flutter/material.dart';
import '../data/budget_mock_data.dart';
import '../models/budget_models.dart';
import '../theme/app_theme.dart';
import '../widgets/status_pill.dart';
import '../app_state.dart';
import '../boq/boq_models.dart';
import '../boq/boq_state.dart';
import '../widgets/project_record.dart';

// ─────────────────────────────────────────────────────────────────────────
// Indian-style ₹ grouping: 2672000 -> "₹26,72,000"
// ─────────────────────────────────────────────────────────────────────────
String _inr(num value, {bool withSymbol = true}) {
  final negative = value < 0;
  final intVal = value.abs().round();
  final s = intVal.toString();
  String grouped;
  if (s.length > 3) {
    final last3 = s.substring(s.length - 3);
    var other = s.substring(0, s.length - 3);
    final re = RegExp(r'(\d)(?=(\d{2})+(?!\d))');
    other = other.replaceAllMapped(re, (m) => '${m[1]},');
    grouped = '$other,$last3';
  } else {
    grouped = s;
  }
  return '${negative ? '-' : ''}${withSymbol ? '₹' : ''}$grouped';
}

String _fmtDate(DateTime d) {
  const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
  return '${d.day} ${months[d.month - 1]} ${d.year}';
}

Color _statusColor(BudgetStatus s) => switch (s) {
  BudgetStatus.onTrack => AppColors.teal,
  BudgetStatus.atRisk => AppColors.amber,
  BudgetStatus.overspent => AppColors.rust,
};

Color _statusBg(BudgetStatus s) => switch (s) {
  BudgetStatus.onTrack => AppColors.tealSoft,
  BudgetStatus.atRisk => AppColors.amberSoft,
  BudgetStatus.overspent => AppColors.rustSoft,
};

Color _expenseStatusColor(ExpenseStatus s) => switch (s) {
  ExpenseStatus.paid => AppColors.green,
  ExpenseStatus.committed => AppColors.amber,
  ExpenseStatus.scheduled => AppColors.teal,
};

Color _expenseStatusBg(ExpenseStatus s) => switch (s) {
  ExpenseStatus.paid => AppColors.greenSoft,
  ExpenseStatus.committed => AppColors.amberSoft,
  ExpenseStatus.scheduled => AppColors.tealSoft,
};

class BudgetTrackerScreen extends StatefulWidget {
  const BudgetTrackerScreen({super.key, required this.appState, required this.boqState});
  final AppState appState;
  final BoqState boqState;

  @override
  State<BudgetTrackerScreen> createState() => _BudgetTrackerScreenState();
}

class _Week {
  _Week(this.weekLabel, this.dateRange, this.totalSpend, this.expenseCount, this.topCategory, this.cumulative);
  final String weekLabel, dateRange, topCategory;
  final double totalSpend, cumulative;
  final int expenseCount;
}

class _BudgetTrackerScreenState extends State<BudgetTrackerScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  String? _projectId;
  String _search = '';
  final Map<String, List<ExpenseEntry>> _expensesByProject = {}; // local only until a backend exists

  AppState get _app => widget.appState;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_app.apiProjects.isEmpty) _app.fetchProjects(query: {'isActive': true, 'limit': 100});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
  Future<void> _onRefresh() async {
    await Future.wait([
      _app.fetchProjects(query: {'isActive': true, 'limit': 100}),
      widget.boqState.reloadDrafts(),
    ]);
  }
  // ── Derived data ──
  ProjectRecord? get _project {
    for (final p in _app.apiProjects) {
      if (p.id == _projectId) return p;
    }
    return null;
  }

  BoqDraft? get _approvedDraft {
    for (final d in widget.boqState.savedDrafts) {
      if (d.project.id == _projectId && d.status == BoqStatus.approved) return d; // newest first
    }
    return null;
  }

  List<ExpenseEntry> get _expenses => _expensesByProject[_projectId ?? ''] ??= [];

  double _sumFor(String category, ExpenseStatus status) => _expenses
      .where((e) => e.category == category && e.status == status)
      .fold<double>(0, (a, e) => a + e.amount);

  List<BudgetCategory> get _categories {
    final d = _approvedDraft;
    if (d == null) return const [];
    return [
      for (final r in d.results)
        BudgetCategory(
          name: r.categoryName,
          boqBudget: r.subtotal,
          actualSpend: _sumFor(r.categoryName, ExpenseStatus.paid),
          committed: _sumFor(r.categoryName, ExpenseStatus.committed),
        ),
    ];
  }

  List<_Week> get _weekly {
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
    final weeks = <_Week>[];
    double cum = 0;
    for (var i = 7; i >= 0; i--) {
      final start = monday.subtract(Duration(days: 7 * i));
      final end = start.add(const Duration(days: 7));
      final inWeek = _expenses
          .where((e) => e.status == ExpenseStatus.paid && !e.date.isBefore(start) && e.date.isBefore(end))
          .toList();
      final total = inWeek.fold<double>(0, (a, e) => a + e.amount);
      cum += total;
      final byCat = <String, double>{};
      for (final e in inWeek) {
        byCat[e.category] = (byCat[e.category] ?? 0) + e.amount;
      }
      final top = byCat.isEmpty
          ? '—'
          : (byCat.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).first.key;
      weeks.add(_Week('W${8 - i}',
          '${_fmtDate(start)} – ${_fmtDate(end.subtract(const Duration(days: 1)))}',
          total, inWeek.length, top, cum));
    }
    return weeks;
  }

  double get _boqTotal => _categories.fold(0, (a, c) => a + c.boqBudget);
  double get _spendTotal => _categories.fold(0, (a, c) => a + c.actualSpend);
  double get _committedTotal => _categories.fold(0, (a, c) => a + c.committed);
  double get _varianceTotal => _boqTotal - _spendTotal - _committedTotal;
  double get _balanceTotal => _varianceTotal.clamp(0, double.infinity);
  double get _percentSpent => _boqTotal <= 0 ? 0 : (_spendTotal / _boqTotal) * 100;

  List<BudgetCategory> get _overspentCategories => _categories.where((c) => c.isOverspent).toList();

  // ── Add / edit expense ──
  Future<void> _showExpenseDialog({ExpenseEntry? existing}) async {
    final cats = _categories;
    if (cats.isEmpty) return;

    final r = await showDialog<_ExpenseResult>(
      context: context,
      builder: (_) => _ExpenseDialog(categories: cats, existing: existing),
    );
    if (r == null || !mounted) return;

    final entry = ExpenseEntry(
      category: r.category,
      title: r.category,
      subtitle: r.description,
      date: existing?.date ?? DateTime.now(),
      vendor: r.vendor.isEmpty ? '—' : r.vendor,
      reference: existing?.reference ?? 'No invoice',
      paymentMode: existing?.paymentMode ?? '—',
      amount: r.amount,
      status: r.status,
      note: existing?.note,
    );
    setState(() {
      final list = _expenses;
      if (existing == null) {
        list.insert(0, entry);
      } else {
        final i = list.indexOf(existing);
        if (i != -1) list[i] = entry;
      }
    });
  }
  Future<void> _showLogExpenseDialog() async {
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    String? category = _categories.first.name;

    final added = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: const Text('Log Expense'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: _categories
                    .map((c) => DropdownMenuItem(value: c.name, child: Text(c.name)))
                    .toList(),
                onChanged: (v) => setDialogState(() => category = v),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Amount (INR)'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.teal, foregroundColor: Colors.white),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (added == true && titleCtrl.text.isNotEmpty) {
      final amount = double.tryParse(amountCtrl.text) ?? 0;
      setState(() {
        _expenses.insert(0, ExpenseEntry(
          category: category ?? '',
          title: category ?? '',
          subtitle: titleCtrl.text,
          date: DateTime.now(),
          vendor: '—',
          reference: 'No invoice',
          paymentMode: '—',
          amount: amount,
          status: ExpenseStatus.paid,
        ));
        final idx = _categories.indexWhere((c) => c.name == category);
        if (idx != -1) {
          final old = _categories[idx];
          _categories[idx] = BudgetCategory(
            name: old.name,
            boqBudget: old.boqBudget,
            actualSpend: old.actualSpend + amount,
            committed: old.committed,
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_app, widget.boqState]),
      builder: (context, _) {
        final projects = _app.apiProjects;
        if (_projectId == null && projects.isNotEmpty) _projectId = projects.first.id;
        final hasBoq = _approvedDraft != null;

        return Scaffold(
          backgroundColor: AppColors.surface,
          floatingActionButton: hasBoq
              ? FloatingActionButton.extended(
            onPressed: () => _showExpenseDialog(),
            backgroundColor: AppColors.teal,
            icon: const Icon(Icons.add),
            label: const Text('Log Expense'),
          )
              : null,
          body: Column(
            children: [
              _buildHeader(projects),
              if (!hasBoq)
                Expanded(child: _buildNoBoq(projects.isEmpty))
              else ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: Column(
                    children: [
                      if (_overspentCategories.isNotEmpty) ...[_buildOverspendAlert(), const SizedBox(height: 10)],
                      _buildSummaryStrip(),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildOverviewTab(),
                      _buildDrillDownTab(),
                      _buildExpenseLogTab(),
                      _buildWeeklyTrendTab(),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(List<ProjectRecord> projects) {
    return Container(
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Budget Tracker', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                projects.isEmpty
                    ? Text(_app.isLoadingProjects ? 'Loading projects…' : 'No projects found',
                    style: const TextStyle(color: AppColors.inkMuted, fontSize: 13))
                    : Container(
                  height: 38,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.line),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _project?.id,
                      isExpanded: true,
                      isDense: true,
                      style: const TextStyle(fontSize: 13, color: AppColors.ink),
                      items: [
                        for (final p in projects)
                          DropdownMenuItem(
                            value: p.id,
                            // Removed overflow: TextOverflow.ellipsis here so full names show cleanly
                            child: Text('${p.projectCode ?? '—'} — ${p.projectName}'),
                          ),
                      ],
                      onChanged: (v) => setState(() => _projectId = v),
                    ),
                  ),
                ),
              ],
            ),
          ),
          TabBar(
            controller: _tabController,
            isScrollable: true,
            labelColor: AppColors.teal,
            unselectedLabelColor: AppColors.inkMuted,
            indicatorColor: AppColors.teal,
            labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            tabs: const [
              Tab(text: 'Overview'),
              Tab(text: 'Category Drill-Down'),
              Tab(text: 'Expense Log'),
              Tab(text: 'Weekly Trend'),
            ],
          ),
          const Divider(height: 1, color: AppColors.line),
        ],
      ),
    );
  }

  Widget _buildNoBoq(bool noProjects) {
    return RefreshIndicator(
        onRefresh: _onRefresh,
        child: LayoutBuilder(
            builder: (context, c) => SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: SizedBox(
                  height: c.maxHeight,
                  child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.account_balance_wallet_outlined, size: 40, color: AppColors.inkFaint),
              const SizedBox(height: 12),
              Text(noProjects ? 'No projects yet' : 'No approved BOQ for this project',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(
                noProjects
                    ? 'Create a project first.'
                    : 'Run a calculation in Cost Calculator and approve it. '
                    'The approved BOQ becomes this project\'s budget.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: AppColors.inkMuted),
              ),
            ],
          ),
        ),
      ),
    ))));
  }

  // ── Overspend alert ──────────────────────────────────────────────────────
  Widget _buildOverspendAlert() {
    final first = _overspentCategories.first;
    final overBy = first.actualSpend - first.boqBudget;
    final pct = (first.actualSpend / first.boqBudget * 100).round();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.rustSoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.rust.withOpacity(0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.warning_amber_rounded, color: AppColors.rust, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Overspend Alert',
                    style: TextStyle(color: AppColors.rust, fontWeight: FontWeight.w800, fontSize: 13)),
                const SizedBox(height: 2),
                Text(
                  '${first.name} is overspent by ${_inr(overBy)} ($pct% of BOQ)'
                      '${_overspentCategories.length > 1 ? ' · +${_overspentCategories.length - 1} more' : ''}',
                  style: const TextStyle(color: AppColors.rust, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Summary strip (horizontal scroll of 5 stat cards) ───────────────────
  Widget _buildSummaryStrip() {
    final stats = [
      (_StatItem('BOQ BUDGET', _inr(_boqTotal), 'Approved BOQ total', AppColors.inkMuted)),
      (_StatItem('ACTUAL SPEND', _inr(_spendTotal), '${_percentSpent.toStringAsFixed(0)}% of BOQ', AppColors.teal)),
      (_StatItem('COMMITTED', _inr(_committedTotal), 'POs raised, not paid', AppColors.amber)),
      (_StatItem('VARIANCE', _inr(_varianceTotal),
          _varianceTotal >= 0 ? 'Under budget' : 'Over budget',
          _varianceTotal >= 0 ? AppColors.green : AppColors.rust)),
      (_StatItem('BALANCE', _inr(_balanceTotal), 'Remaining to spend', AppColors.teal)),
    ];
    return SizedBox(
      height: 84,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: stats.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final s = stats[i];
          return Container(
            width: 148,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.label, style: const TextStyle(color: AppColors.inkFaint, fontSize: 9.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 3),
                Text(s.value,
                    style: TextStyle(color: s.color, fontSize: 16, fontWeight: FontWeight.w800, fontFamily: 'monospace'),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(s.subtitle, style: const TextStyle(color: AppColors.inkFaint, fontSize: 9.5),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          );
        },
      ),
    );
  }

  // ── Tab 1: Overview ──────────────────────────────────────────────────────
  Widget _buildOverviewTab() {
    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        children: [
          const Text('Budget vs Actual — By Category',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
          const SizedBox(height: 4),
          Row(
            children: [
              _legendDot(AppColors.teal, 'Spent'),
              const SizedBox(width: 14),
              _legendDot(const Color(0xFFF4C7B8), 'Committed'),
              const SizedBox(width: 14),
              _legendDot(AppColors.line, 'Remaining'),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.line),
            ),
            child: Column(
              children: _categories.map((c) => _categoryBarRow(c)).toList(),
            ),
          ),
          const SizedBox(height: 20),
          const Text('Budget Health', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Expanded(
                      child: Text('Overall Spend', style: TextStyle(color: AppColors.inkMuted, fontSize: 12)),
                    ),
                  ],
                ),
                Text('${_percentSpent.toStringAsFixed(0)}%',
                    style: const TextStyle(color: AppColors.teal, fontSize: 30, fontWeight: FontWeight.w800)),
                const Text('of approved BOQ spent', style: TextStyle(color: AppColors.inkFaint, fontSize: 11)),
                const SizedBox(height: 14),
                ...(List.of(_categories)
                  ..sort((a, b) => b.percentSpent.compareTo(a.percentSpent)))
                    .take(6)
                    .map((c) => _miniHealthRow(c)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 8, height: 8, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
      const SizedBox(width: 5),
      Text(label, style: const TextStyle(color: AppColors.inkFaint, fontSize: 11)),
    ]);
  }

  Widget _categoryBarRow(BudgetCategory c) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
              ),
              Text('BOQ: ${_inr(c.boqBudget)}', style: const TextStyle(color: AppColors.inkFaint, fontSize: 10.5)),
            ],
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              Text('Spent: ${_inr(c.actualSpend)}',
                  style: TextStyle(
                      color: c.isOverspent ? AppColors.rust : AppColors.teal,
                      fontSize: 11,
                      fontWeight: FontWeight.w700)),
              const SizedBox(width: 8),
              Text('${c.percentSpent.toStringAsFixed(0)}%',
                  style: TextStyle(
                      color: c.isOverspent ? AppColors.rust : AppColors.inkMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 6),
          _segmentedBar(c),
        ],
      ),
    );
  }

  Widget _segmentedBar(BudgetCategory c) {
    return LayoutBuilder(builder: (context, constraints) {
      final totalW = constraints.maxWidth;
      if (c.isOverspent) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: Container(width: totalW, height: 8, color: AppColors.rust),
        );
      }
      final boq = c.boqBudget <= 0 ? 1.0 : c.boqBudget;
      final spentF = (c.actualSpend / boq).clamp(0.0, 1.0);
      final commF = (c.committed / boq).clamp(0.0, 1.0 - spentF);
      final spentW = totalW * spentF;
      final commW = totalW * commF;
      final remW = (totalW - spentW - commW).clamp(0.0, totalW);
      return ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: SizedBox(
          height: 8,
          width: totalW,
          child: Row(children: [
            Container(width: spentW, color: AppColors.teal),
            Container(width: commW, color: const Color(0xFFF4C7B8)),
            Container(width: remW, color: AppColors.line),
          ]),
        ),
      );
    });
  }

  Widget _miniHealthRow(BudgetCategory c) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            child: Text(c.name,
                style: const TextStyle(fontSize: 11, color: AppColors.inkMuted, fontWeight: FontWeight.w600),
                maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: (c.percentSpent / 100).clamp(0, 1),
                minHeight: 6,
                backgroundColor: AppColors.line,
                valueColor: AlwaysStoppedAnimation(_statusColor(c.status)),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 34,
            child: Text('${c.percentSpent.toStringAsFixed(0)}%',
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: _statusColor(c.status))),
          ),
        ],
      ),
    );
  }

  // ── Tab 2: Category Drill-Down ───────────────────────────────────────────
  Widget _buildDrillDownTab() {
    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        itemCount: _categories.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final c = _categories[i];
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                    ),
                    StatusPill(label: c.status.label, color: _statusColor(c.status), background: _statusBg(c.status)),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 18,
                  runSpacing: 6,
                  children: [
                    _kv('BOQ Budget', _inr(c.boqBudget)),
                    _kv('Actual Spend', _inr(c.actualSpend), color: c.isOverspent ? AppColors.rust : null),
                    if (c.committed > 0) _kv('Committed', _inr(c.committed)),
                    _kv('Variance', _inr(c.variance), color: c.variance < 0 ? AppColors.rust : AppColors.green),
                  ],
                ),
                const SizedBox(height: 10),
                _segmentedBar(c),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _kv(String label, String value, {Color? color}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: AppColors.inkFaint, fontSize: 10, fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(color: color ?? AppColors.inkMuted, fontSize: 13, fontWeight: FontWeight.w700)),
      ],
    );
  }

  // ── Tab 3: Expense Log ───────────────────────────────────────────────────
  Widget _buildExpenseLogTab() {
    final q = _search.trim().toLowerCase();
    final shown = _expenses.where((e) =>
    q.isEmpty || '${e.category} ${e.subtitle} ${e.vendor}'.toLowerCase().contains(q)).toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            onChanged: (v) => setState(() => _search = v),
            decoration: InputDecoration(
              hintText: 'Search expenses...',
              prefixIcon: const Icon(Icons.search, size: 20),
              isDense: true,
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppColors.line)),
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _onRefresh,
            child: shown.isEmpty
                ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(
                  height: 200,
                  child: Center(
                    child: Text(
                      _expenses.isEmpty ? 'No expenses logged yet' : 'No expenses match your search',
                      style: const TextStyle(color: AppColors.inkMuted),
                    ),
                  ),
                ),
              ],
            )
                : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
              itemCount: shown.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) => _expenseCard(shown[i]),
            ),
          ),
        ),
      ],
    );
  }

  Widget _expenseCard(ExpenseEntry e) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(e.category.toUpperCase(),
                    style: const TextStyle(color: AppColors.inkFaint, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 0.3)),
                const SizedBox(height: 2),
                Text(e.subtitle, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                const SizedBox(height: 4),
                Text(
                  '${_fmtDate(e.date)} · ${e.vendor} · ${e.reference} · ${e.paymentMode}',
                  style: const TextStyle(color: AppColors.inkMuted, fontSize: 11),
                ),
                if (e.note != null) ...[
                  const SizedBox(height: 2),
                  Text(e.note!, style: const TextStyle(color: AppColors.inkFaint, fontSize: 10.5, fontStyle: FontStyle.italic)),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(_inr(e.amount), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              const SizedBox(height: 4),
              StatusPill(label: e.status.label, color: _expenseStatusColor(e.status), background: _expenseStatusBg(e.status)),
              const SizedBox(height: 4),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 16, color: AppColors.inkFaint),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () => _showExpenseDialog(existing: e),
                  ),
                  const SizedBox(width: 10),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 16, color: AppColors.inkFaint),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () => setState(() => _expenses.remove(e)),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Tab 4: Weekly Trend ──────────────────────────────────────────────────
  Widget _buildWeeklyTrendTab() {
    final weekly = _weekly;
    final maxSpend = weekly.map((w) => w.totalSpend).fold(0.0, (a, b) => a > b ? a : b);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Weekly Spend Trend — Last 8 Weeks',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
              const SizedBox(height: 14),
              SizedBox(
                height: 140,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: weekly.map((w) {
                    final h = maxSpend <= 0 ? 4.0 : (w.totalSpend / maxSpend) * 110 + (w.totalSpend > 0 ? 6 : 2);
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Container(
                              height: h,
                              decoration: BoxDecoration(
                                color: w.totalSpend > 0 ? AppColors.teal : AppColors.line,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(w.weekLabel, style: const TextStyle(fontSize: 10, color: AppColors.inkFaint)),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const Text('Weekly Summary', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
        const SizedBox(height: 10),
        ...weekly.map((w) => Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 88,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(w.weekLabel, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                    Text(w.dateRange, style: const TextStyle(color: AppColors.inkFaint, fontSize: 9.5)),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${w.expenseCount} expense${w.expenseCount == 1 ? '' : 's'}',
                        style: const TextStyle(color: AppColors.inkMuted, fontSize: 11)),
                    Text('Top: ${w.topCategory}', style: const TextStyle(color: AppColors.inkFaint, fontSize: 10.5)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(_inr(w.totalSpend), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                  Text('Cum. ${_inr(w.cumulative)}', style: const TextStyle(color: AppColors.inkFaint, fontSize: 9.5)),
                ],
              ),
            ],
          ),
        )),
      ],
    );
  }
}

class _StatItem {
  final String label;
  final String value;
  final String subtitle;
  final Color color;
  _StatItem(this.label, this.value, this.subtitle, this.color);
}

class _ExpenseResult {
  const _ExpenseResult(this.category, this.description, this.vendor, this.amount, this.status);
  final String category, description, vendor;
  final double amount;
  final ExpenseStatus status;
}

class _ExpenseDialog extends StatefulWidget {
  const _ExpenseDialog({required this.categories, this.existing});
  final List<BudgetCategory> categories;
  final ExpenseEntry? existing;

  @override
  State<_ExpenseDialog> createState() => _ExpenseDialogState();
}

class _ExpenseDialogState extends State<_ExpenseDialog> {
  late final TextEditingController _desc;
  late final TextEditingController _amount;
  late final TextEditingController _vendor;
  late String _category;
  late ExpenseStatus _status;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _desc = TextEditingController(text: e?.subtitle ?? '');
    _amount = TextEditingController(text: e == null ? '' : e.amount.toStringAsFixed(0));
    _vendor = TextEditingController(text: (e != null && e.vendor != '—') ? e.vendor : '');
    _category = widget.categories.any((c) => c.name == e?.category)
        ? e!.category
        : widget.categories.first.name;
    _status = e?.status ?? ExpenseStatus.paid;
  }

  @override
  void dispose() {
    _desc.dispose();
    _amount.dispose();
    _vendor.dispose();
    super.dispose();
  }

  void _save() {
    final amt = double.tryParse(_amount.text.trim()) ?? 0;
    if (_desc.text.trim().isEmpty || amt <= 0) {
      setState(() => _error = 'Enter a description and an amount greater than 0.');
      return;
    }
    Navigator.pop(context,
        _ExpenseResult(_category, _desc.text.trim(), _vendor.text.trim(), amt, _status));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      title: Text(widget.existing == null ? 'Log Expense' : 'Edit Expense'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(_error!, style: const TextStyle(color: AppColors.rust, fontSize: 12)),
              ),
            DropdownButtonFormField<String>(
              value: _category,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Category'),
              items: widget.categories
                  .map((c) => DropdownMenuItem(value: c.name, child: Text(c.name)))
                  .toList(),
              onChanged: (v) => setState(() => _category = v ?? _category),
            ),
            const SizedBox(height: 10),
            TextField(controller: _desc, decoration: const InputDecoration(labelText: 'Description')),
            const SizedBox(height: 10),
            TextField(controller: _vendor, decoration: const InputDecoration(labelText: 'Vendor (optional)')),
            const SizedBox(height: 10),
            TextField(
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Amount (INR)'),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<ExpenseStatus>(
              value: _status,
              decoration: const InputDecoration(labelText: 'Status'),
              items: ExpenseStatus.values
                  .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
                  .toList(),
              onChanged: (v) => setState(() => _status = v ?? _status),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.teal, foregroundColor: Colors.white),
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}