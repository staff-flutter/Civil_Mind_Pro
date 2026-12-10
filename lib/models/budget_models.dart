// MERGE NOTE: these are new model classes for the Budget Tracker feature.
// Drop into lib/models/ (or merge into your existing models.dart) alongside
// your Project/ProjectStatus etc.

class BudgetCategory {
  final String name;
  final double boqBudget;
  final double actualSpend;
  final double committed;

  const BudgetCategory({
    required this.name,
    required this.boqBudget,
    required this.actualSpend,
    this.committed = 0,
  });

  double get variance => boqBudget - actualSpend - committed;
  double get percentSpent => boqBudget <= 0 ? 0 : (actualSpend / boqBudget) * 100;
  bool get isOverspent => actualSpend > boqBudget;

  BudgetStatus get status {
    if (isOverspent) return BudgetStatus.overspent;
    if (percentSpent >= 85) return BudgetStatus.atRisk;
    return BudgetStatus.onTrack;
  }
}

enum BudgetStatus { onTrack, atRisk, overspent }

extension BudgetStatusX on BudgetStatus {
  String get label => switch (this) {
    BudgetStatus.onTrack => 'On Track',
    BudgetStatus.atRisk => 'At Risk',
    BudgetStatus.overspent => 'Overspent',
  };
}

enum ExpenseStatus { paid, committed, scheduled }

extension ExpenseStatusX on ExpenseStatus {
  String get label => switch (this) {
    ExpenseStatus.paid => 'Paid',
    ExpenseStatus.committed => 'Committed',
    ExpenseStatus.scheduled => 'Scheduled',
  };
}

class ExpenseEntry {
  final String category;
  final String title;
  final String subtitle; // e.g. "M20 — slab FF, 18 cum (advance PO)"
  final DateTime date;
  final String vendor;
  final String reference; // invoice no. / "No invoice"
  final String paymentMode;
  final String? note; // e.g. "Scheduled for next week"
  final double amount;
  final ExpenseStatus status;

  const ExpenseEntry({
    required this.category,
    required this.title,
    required this.subtitle,
    required this.date,
    required this.vendor,
    required this.reference,
    required this.paymentMode,
    this.note,
    required this.amount,
    required this.status,
  });
}

class WeeklySpend {
  final String weekLabel; // "W1"
  final String dateRange; // "24 Jul – 30 Jul"
  final int expenseCount;
  final double totalSpend;
  final double cumulative;
  final String topCategory; // "—" if none

  const WeeklySpend({
    required this.weekLabel,
    required this.dateRange,
    required this.expenseCount,
    required this.totalSpend,
    required this.cumulative,
    this.topCategory = '—',
  });
}