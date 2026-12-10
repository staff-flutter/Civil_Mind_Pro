// MERGE NOTE: sample data for the Budget Tracker screen. Wire this up to
// your real project/expense API later — shapes mirror what the screen needs.

import '../models/budget_models.dart';


const String mockProjectLabel = 'VL-2026-001 — Arjun Subramanian';

final List<BudgetCategory> mockBudgetCategories = [
  const BudgetCategory(name: 'Brickwork', boqBudget: 285000, actualSpend: 172800),
  const BudgetCategory(name: 'Concrete Mix', boqBudget: 410000, actualSpend: 265000, committed: 112000),
  const BudgetCategory(name: 'Plastering', boqBudget: 195000, actualSpend: 48000),
  const BudgetCategory(name: 'Steel / RCC', boqBudget: 620000, actualSpend: 780000, committed: 160000),
  const BudgetCategory(name: 'Foundation & PCC', boqBudget: 142000, actualSpend: 110000),
  const BudgetCategory(name: 'Flooring & Tiling', boqBudget: 230000, actualSpend: 0),
  const BudgetCategory(name: 'Waterproofing', boqBudget: 88000, actualSpend: 22000),
  const BudgetCategory(name: 'Paint & Putty', boqBudget: 145000, actualSpend: 0),
  const BudgetCategory(name: 'RCC Slab', boqBudget: 380000, actualSpend: 42000, committed: 112000),
  const BudgetCategory(name: 'Earthwork', boqBudget: 65000, actualSpend: 0),
  const BudgetCategory(name: 'Electrical', boqBudget: 112000, actualSpend: 0),
];

final List<ExpenseEntry> mockExpenses = [
  ExpenseEntry(
    category: 'Concrete Mix',
    title: 'Concrete Mix',
    subtitle: 'M20 — slab FF, 18 cum (advance PO)',
    date: DateTime(2026, 5, 20),
    vendor: 'Ready-Mix Chennai',
    reference: 'INV-2026-172',
    paymentMode: 'Bank Transfer',
    note: 'Scheduled for next week',
    amount: 112000,
    status: ExpenseStatus.committed,
  ),
  ExpenseEntry(
    category: 'RCC Slab',
    title: 'RCC Slab',
    subtitle: 'RCC slab GF shuttering & centering labour',
    date: DateTime(2026, 5, 14),
    vendor: 'Senthil Contractor',
    reference: 'No invoice',
    paymentMode: 'Cash',
    amount: 42000,
    status: ExpenseStatus.paid,
  ),
  ExpenseEntry(
    category: 'Brickwork',
    title: 'Brickwork',
    subtitle: 'OPC 53 cement — 120 bags for brickwork mortar',
    date: DateTime(2026, 5, 12),
    vendor: 'Ultratech Dealer',
    reference: 'INV-2026-138',
    paymentMode: 'Bank Transfer',
    amount: 46800,
    status: ExpenseStatus.paid,
  ),
];

final List<WeeklySpend> mockWeeklySpend = [
  const WeeklySpend(weekLabel: 'W1', dateRange: '24 Jul – 30 Jul', expenseCount: 0, totalSpend: 0, cumulative: 0),
  const WeeklySpend(weekLabel: 'W2', dateRange: '31 Jul – 6 Aug', expenseCount: 0, totalSpend: 0, cumulative: 0),
  const WeeklySpend(weekLabel: 'W3', dateRange: '7 Aug – 13 Aug', expenseCount: 0, totalSpend: 0, cumulative: 0),
  const WeeklySpend(weekLabel: 'W4', dateRange: '14 Aug – 20 Aug', expenseCount: 0, totalSpend: 0, cumulative: 0),
  const WeeklySpend(weekLabel: 'W5', dateRange: '21 Aug – 27 Aug', expenseCount: 0, totalSpend: 0, cumulative: 0),
  const WeeklySpend(weekLabel: 'W6', dateRange: '28 Aug – 3 Sept', expenseCount: 0, totalSpend: 0, cumulative: 0),
  const WeeklySpend(weekLabel: 'W7', dateRange: '4 Sept – 10 Sept', expenseCount: 2, totalSpend: 158800, cumulative: 158800, topCategory: 'Brickwork'),
  const WeeklySpend(weekLabel: 'W8', dateRange: '11 Sept – 17 Sept', expenseCount: 1, totalSpend: 112000, cumulative: 270800, topCategory: 'Concrete Mix'),
];