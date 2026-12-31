/// Synthetic INR demo dataset seeder for local device previews.
///
/// Invoked only when compiled with `--dart-define=SEED_DEMO=true` and only
/// when the ledger has no accounts yet. All amounts are integer paise.
library;

import '../../domain/ledger.dart';
import 'ledger_db.dart';

/// Seeds a realistic synthetic INR dataset spanning the last 3 months.
Future<void> seedDemoData(LedgerDb db) async {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  DateTime daysAgo(int d) => DateTime(today.year, today.month, today.day - d);
  DateTime monthStart(int offset) => DateTime(today.year, today.month + offset, 1);

  await db.setup('HDFC Savings', 'bank', 4250000, 1); // ₹42,500.00
  await db.account(null, 'ICICI Current', 'bank', opening: 1850000); // ₹18,500.00
  await db.account(null, 'Cash Wallet', 'cash', opening: 450000); // ₹4,500.00

  final ledger = await db.load();
  String acct(String name) =>
      ledger.accounts.firstWhere((a) => a.name == name).id;
  String cat(String name) =>
      ledger.categories.firstWhere((c) => c.name == name).id;

  final hdfc = acct('HDFC Savings');
  final icici = acct('ICICI Current');
  final cash = acct('Cash Wallet');

  final groceries = cat('Groceries');
  final dining = cat('Dining');
  final transport = cat('Transport');
  final household = cat('Household');
  final bills = cat('Bills');
  final personalCare = cat('Personal Care');
  final health = cat('Health');
  final shopping = cat('Shopping');
  final salary = cat('Salary');
  final freelance = cat('Freelance');
  final gift = cat('Gift');

  // Budgets for previous month and current month.
  await db.budget(monthStart(-1), 4500000, {
    groceries: 1200000,
    dining: 600000,
    transport: 450000,
    bills: 900000,
    household: 500000,
    shopping: 500000,
  });
  await db.budget(monthStart(0), 4800000, {
    groceries: 1200000,
    dining: 650000,
    transport: 450000,
    bills: 950000,
    household: 500000,
    shopping: 600000,
  });

  final entries = <Entry>[
    // --- Two months ago ---
    Entry(
      id: 'demo-inc-m2-1',
      kind: 'income',
      date: monthStart(-2).add(const Duration(days: 0)),
      accountId: hdfc,
      amount: 8500000,
      lines: [Line(salary, 8500000)],
      merchant: 'Acme Technologies',
      method: 'NEFT',
    ),
    Entry(
      id: 'demo-exp-m2-1',
      kind: 'purchase',
      date: monthStart(-2).add(const Duration(days: 4)),
      accountId: hdfc,
      amount: 820000,
      lines: [Line(bills, 820000, 'Electricity, fiber, mobile')],
      merchant: 'BESCOM & Airtel',
      method: 'UPI',
    ),
    Entry(
      id: 'demo-exp-m2-2',
      kind: 'purchase',
      date: monthStart(-2).add(const Duration(days: 9)),
      accountId: hdfc,
      amount: 980000,
      lines: [
        Line(groceries, 680000, 'Monthly pantry'),
        Line(household, 300000, 'Cleaning supplies'),
      ],
      merchant: 'DMart Ready',
      method: 'Card',
    ),
    Entry(
      id: 'demo-exp-m2-3',
      kind: 'purchase',
      date: monthStart(-2).add(const Duration(days: 14)),
      accountId: icici,
      amount: 540000,
      lines: [Line(dining, 540000)],
      merchant: 'Third Wave & Swiggy',
      method: 'UPI',
    ),
    Entry(
      id: 'demo-exp-m2-4',
      kind: 'purchase',
      date: monthStart(-2).add(const Duration(days: 18)),
      accountId: cash,
      amount: 320000,
      lines: [Line(transport, 320000, 'Fuel & metro')],
      merchant: 'IndianOil',
      method: 'Cash',
    ),
    Entry(
      id: 'demo-exp-m2-5',
      kind: 'purchase',
      date: monthStart(-2).add(const Duration(days: 22)),
      accountId: hdfc,
      amount: 460000,
      lines: [Line(shopping, 460000)],
      merchant: 'Myntra',
      method: 'Card',
    ),

    // --- Previous month ---
    Entry(
      id: 'demo-inc-m1-1',
      kind: 'income',
      date: monthStart(-1),
      accountId: hdfc,
      amount: 8500000,
      lines: [Line(salary, 8500000)],
      merchant: 'Acme Technologies',
      method: 'NEFT',
    ),
    Entry(
      id: 'demo-inc-m1-2',
      kind: 'income',
      date: monthStart(-1).add(const Duration(days: 15)),
      accountId: icici,
      amount: 1200000,
      lines: [Line(freelance, 1200000)],
      merchant: 'Studio Design Retainer',
      method: 'IMPS',
    ),
    Entry(
      id: 'demo-exp-m1-1',
      kind: 'purchase',
      date: monthStart(-1).add(const Duration(days: 3)),
      accountId: hdfc,
      amount: 890000,
      lines: [Line(bills, 890000)],
      merchant: 'Utilities Bundle',
      method: 'UPI',
    ),
    Entry(
      id: 'demo-exp-m1-2',
      kind: 'purchase',
      date: monthStart(-1).add(const Duration(days: 7)),
      accountId: hdfc,
      amount: 1120000,
      lines: [
        Line(groceries, 760000, 'Produce & staples'),
        Line(household, 220000, 'Kitchen items'),
        Line(personalCare, 140000, 'Toiletries'),
      ],
      merchant: 'BigBasket',
      method: 'UPI',
    ),
    Entry(
      id: 'demo-exp-m1-3',
      kind: 'purchase',
      date: monthStart(-1).add(const Duration(days: 12)),
      accountId: icici,
      amount: 640000,
      lines: [Line(dining, 640000)],
      merchant: 'Toit & Zomato',
      method: 'Card',
    ),
    Entry(
      id: 'demo-exp-m1-4',
      kind: 'purchase',
      date: monthStart(-1).add(const Duration(days: 16)),
      accountId: hdfc,
      amount: 410000,
      lines: [Line(transport, 410000)],
      merchant: 'Uber & Fuel',
      method: 'UPI',
    ),
    Entry(
      id: 'demo-exp-m1-5',
      kind: 'purchase',
      date: monthStart(-1).add(const Duration(days: 20)),
      accountId: hdfc,
      amount: 285000,
      lines: [Line(health, 285000)],
      merchant: 'Apollo Pharmacy',
      method: 'Card',
    ),
    Entry(
      id: 'demo-exp-m1-6',
      kind: 'purchase',
      date: monthStart(-1).add(const Duration(days: 24)),
      accountId: icici,
      amount: 495000,
      lines: [Line(shopping, 495000)],
      merchant: 'Amazon India',
      method: 'Card',
    ),
    Entry(
      id: 'demo-trf-m1-1',
      kind: 'transfer',
      date: monthStart(-1).add(const Duration(days: 10)),
      accountId: hdfc,
      toId: cash,
      amount: 500000,
      note: 'ATM withdrawal',
    ),

    // --- Current month ---
    Entry(
      id: 'demo-inc-c-1',
      kind: 'income',
      date: monthStart(0),
      accountId: hdfc,
      amount: 8800000,
      lines: [Line(salary, 8800000)],
      merchant: 'Acme Technologies',
      method: 'NEFT',
    ),
    Entry(
      id: 'demo-inc-c-2',
      kind: 'income',
      date: daysAgo(9),
      accountId: icici,
      amount: 500000,
      lines: [Line(gift, 500000)],
      merchant: 'Family Gift',
      method: 'UPI',
    ),
    Entry(
      id: 'demo-exp-c-1',
      kind: 'purchase',
      date: daysAgo(24).isBefore(monthStart(0)) ? monthStart(0) : daysAgo(24),
      accountId: hdfc,
      amount: 795000,
      lines: [Line(bills, 795000, 'Rent utils & broadband')],
      merchant: 'ACT Fibernet & BESCOM',
      method: 'UPI',
    ),
    Entry(
      id: 'demo-exp-c-2',
      kind: 'purchase',
      date: daysAgo(12),
      accountId: hdfc,
      amount: 428500,
      lines: [
        Line(groceries, 285000, 'Vegetables & dairy'),
        Line(household, 93500, 'Detergent & tissues'),
        Line(personalCare, 50000, 'Soap & skincare'),
      ],
      merchant: 'Blinkit',
      note: 'Split household run',
      method: 'UPI',
    ),
    Entry(
      id: 'demo-exp-c-3',
      kind: 'purchase',
      date: daysAgo(10),
      accountId: icici,
      amount: 185000,
      lines: [Line(dining, 185000, 'Team lunch')],
      merchant: 'Burma Burma',
      method: 'Card',
    ),
    Entry(
      id: 'demo-exp-c-4',
      kind: 'purchase',
      date: daysAgo(8),
      accountId: cash,
      amount: 145000,
      lines: [Line(transport, 145000, 'Auto & metro card')],
      merchant: 'Namma Metro',
      method: 'Cash',
    ),
    Entry(
      id: 'demo-exp-c-5',
      kind: 'purchase',
      date: daysAgo(6),
      accountId: hdfc,
      amount: 342000,
      lines: [Line(groceries, 342000)],
      merchant: 'DMart',
      method: 'UPI',
    ),
    Entry(
      id: 'demo-trf-c-1',
      kind: 'transfer',
      date: daysAgo(5),
      accountId: hdfc,
      toId: icici,
      amount: 1000000,
      note: 'Move to spending account',
    ),
    Entry(
      id: 'demo-exp-c-6',
      kind: 'purchase',
      date: daysAgo(4),
      accountId: icici,
      amount: 269000,
      lines: [Line(shopping, 269000, 'Running shoes')],
      merchant: 'Decathlon',
      method: 'Card',
    ),
    Entry(
      id: 'demo-exp-c-7',
      kind: 'purchase',
      date: daysAgo(3),
      accountId: hdfc,
      amount: 128000,
      lines: [Line(health, 128000, 'Lab checkup')],
      merchant: '1mg Diagnostics',
      method: 'UPI',
    ),
    Entry(
      id: 'demo-exp-c-8',
      kind: 'purchase',
      date: daysAgo(2),
      accountId: icici,
      amount: 162000,
      lines: [Line(dining, 162000, 'Dinner out')],
      merchant: 'Corner House & Vidyarthi',
      method: 'UPI',
    ),
    Entry(
      id: 'demo-exp-c-9',
      kind: 'purchase',
      date: daysAgo(1),
      accountId: cash,
      amount: 84000,
      lines: [Line(groceries, 84000, 'Fresh fruit')],
      merchant: 'Local Market',
      method: 'Cash',
    ),
    Entry(
      id: 'demo-exp-c-10',
      kind: 'purchase',
      date: today,
      accountId: hdfc,
      amount: 46000,
      lines: [Line(dining, 46000, 'Morning coffee')],
      merchant: 'Blue Tokai',
      method: 'UPI',
    ),
    Entry(
      id: 'demo-void-c-1',
      kind: 'purchase',
      date: daysAgo(7),
      accountId: cash,
      amount: 50000,
      lines: [Line(dining, 50000)],
      merchant: 'Duplicate Entry',
    ),
  ];

  for (final e in entries) {
    await db.save(e);
  }
  await db.voidEvent('demo-void-c-1', true);
  await db.preferences({'hide_amounts': 'false'});
}
