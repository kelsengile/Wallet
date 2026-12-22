import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../core/constants.dart';
import '../core/screens/trash.dart'; // showConfirmDialog
import '../core/themes.dart';
import '../core/utils.dart';
import 'helper.dart';

/// Saved in the note of every generated row, so loading again replaces
/// the old test rows instead of doubling them.
const _marker = '[test-data]';
const _months = 30; // 2.5 years

/// Adds test accounts and transactions. Returns how many transactions.
Future<int> loadTestData() async {
  final db = await DatabaseHelper.instance.database;
  final now = Utils.now();
  final rnd = Random(42);
  var count = 0;

  await db.transaction((txn) async {
    await txn.delete('transactions', where: 'note = ?', whereArgs: [_marker]);

    Future<int> idOf(String table, String name) async {
      final rows = await txn.query(table, where: 'name = ?', whereArgs: [name]);
      final found = rows.isNotEmpty ? rows : await txn.query(table, limit: 1);
      return found.first['id'] as int;
    }

    /// Reuses the account with this name, or creates it.
    Future<int> account(String name, String type, String category) async {
      final rows = await txn.query(
        'accounts',
        where: 'LOWER(name) = ? AND deleted_at IS NULL',
        whereArgs: [name.toLowerCase()],
      );
      if (rows.isNotEmpty) return rows.first['id'] as int;
      final id = await txn.insert('accounts', {
        'name': name,
        'type_id': await idOf('account_types', type),
        'category_id': await idOf('account_categories', category),
        'initial_balance': 0,
      });
      // Drop a leftover app link or theme that belonged to an old account.
      final link = await txn.query(
        'settings',
        where: 'name = ?',
        whereArgs: ['accountApp.$id'],
      );
      if (link.isNotEmpty &&
          !'${link.first['value']}'.toLowerCase().contains(name.toLowerCase())) {
        await txn.delete(
          'settings',
          where: 'name = ?',
          whereArgs: ['accountApp.$id'],
        );
      }
      await txn.delete(
        'settings',
        where: 'name = ?',
        whereArgs: ['accountTheme.$id'],
      );
      return id;
    }

    final cash = await account('Cash', 'Cash', 'Personal');
    final bills = await account('Bills', 'Cash', 'Work');
    final paypal = await account('Paypal', 'E-Wallet', 'Personal');
    final gcash = await account('Gcash', 'E-Wallet', 'Investment');
    final bpi = await account('BPI', 'Bank', 'Savings');
    final bdo = await account('BDO', 'Bank', 'Savings');
    // New accounts.
    final mari = await account('MariBank', 'Digital Bank', 'Savings');
    final gotyme = await account('GoTyme', 'Digital Bank', 'Spending');
    final maya = await account('Maya', 'E-Wallet', 'Spending');
    final credit = await account('Credit Card', 'Credit', 'Spending');
    final invest = await account('Investments', 'Investment', 'Future');
    final emergency = await account('Emergency Fund', 'Digital Bank', 'Emergency');

    final cats = <String, int>{
      for (final c in await txn.query('categories'))
        '${c['kind']}:${c['name']}': c['id'] as int,
    };
    final balance = <int, int>{
      for (final r in await txn.query('account_balances'))
        r['account_id'] as int: (r['balance'] as num).toInt(),
    };

    final batch = txn.batch();
    var day = DateTime(now.year, now.month - _months, 1);

    int between(int lo, int hi) => lo + rnd.nextInt(hi - lo + 1);
    bool chance(int percent) => rnd.nextInt(100) < percent;
    int pick(List<int> list) => list[rnd.nextInt(list.length)];

    void add(
      String type,
      String title,
      int pesos,
      int from, {
      int? to,
      String? category,
    }) {
      final date = DateTime(
        day.year,
        day.month,
        day.day,
        between(7, 21),
        between(0, 59),
      );
      if (date.isAfter(now) || pesos <= 0) return;
      final amount = pesos * AppConstants.centavosPerPeso;
      batch.insert('transactions', {
        'type': type,
        'title': title,
        'amount': amount,
        'account_id': from,
        'to_account_id': to,
        'category_id': type == 'transfer'
            ? cats['transfer:Transfer']
            : cats['$type:$category'],
        'note': _marker,
        'date': date.toIso8601String(),
      });
      balance[from] =
          (balance[from] ?? 0) + (type == 'income' ? amount : -amount);
      if (to != null) balance[to] = (balance[to] ?? 0) + amount;
      count++;
    }

    int pesosIn(int id) => (balance[id] ?? 0) ~/ AppConstants.centavosPerPeso;

    void income(String title, int pesos, int to, String category) =>
        add('income', title, pesos, to, category: category);

    void move(String title, int pesos, int from, int to) =>
        add('transfer', title, pesos, from, to: to);

    /// Tops the account up from BPI first if it is short.
    void spend(String title, int pesos, int from, String category) {
      if (from != credit && pesosIn(from) < pesos) {
        move('Top up', pesos + between(1, 4) * 1000, bpi, from);
      }
      add('expense', title, pesos, from, category: category);
    }

    while (!day.isAfter(now)) {
      final d = day.day;
      final lastDay = DateTime(day.year, day.month + 1, 0).day;
      final weekday = day.weekday <= DateTime.friday;

      // ----- Income and savings -----
      if (d == 15 || d == lastDay) {
        income('Salary', between(27000, 29000), bpi, 'Salary');
      }
      if (day.month == 12 && d == 15) {
        income('13th month pay', 52000, bpi, 'Bonus');
      }
      if (d == 16) {
        move('Savings', 5000, bpi, bdo);
        move('Emergency fund', 3000, bpi, emergency);
        move('Invest', 3000, bpi, invest);
        move('Bills budget', 14000, bpi, bills);
        move('MariBank savings', 2000, bpi, mari);
        move('GoTyme budget', 2000, bpi, gotyme);
      }
      if (d == 20 && chance(85)) {
        income('Freelance project', between(4000, 12000), paypal, 'Freelance');
      }
      if (d == 22 && pesosIn(paypal) > 3000) {
        move('PayPal cash out', pesosIn(paypal) - 1000, paypal, gcash);
      }
      if (d == lastDay) {
        income('Interest', between(30, 120), bdo, 'Investment');
        income('Interest', between(20, 90), mari, 'Investment');
        if (day.month % 3 == 0) {
          income('Dividends', between(400, 1500), invest, 'Investment');
        }
      }

      // ----- Monthly bills -----
      if (d == 1) spend('Rent', 9000, bills, 'Bills');
      if (d == 5) {
        spend('Electricity', between(1600, 3200), bills, 'Bills');
        spend('Water', between(300, 650), bills, 'Bills');
      }
      if (d == 10) {
        spend('Internet', 1699, bills, 'Bills');
        spend('Phone plan', 599, gcash, 'Bills');
      }
      if (d == 25 && pesosIn(credit) < 0) {
        move('Credit card payment', -pesosIn(credit), bpi, credit);
      }

      // ----- Daily life -----
      spend('Meal', between(70, 280), pick([cash, gcash, maya]), 'Food');
      if (chance(45)) {
        spend('Snacks', between(40, 180), pick([cash, gcash]), 'Food');
      }
      if (weekday && chance(75)) {
        spend('Commute', between(30, 180), pick([cash, gcash]), 'Transportation');
      }
      if (day.weekday == DateTime.saturday) {
        spend('Groceries', between(900, 2500), pick([gotyme, credit]), 'Food');
      }
      if (chance(9)) {
        spend('Shopping', between(250, 2800), pick([credit, maya, gcash]), 'Shopping');
      }
      if (chance(7)) {
        spend('Movies and games', between(150, 900), pick([maya, gotyme]), 'Entertainment');
      }
      if (chance(3)) {
        spend('Pharmacy', between(150, 1500), pick([cash, gcash]), 'Health');
      }
      if (chance(3)) spend('Gym', between(150, 500), maya, 'Sports');
      if (chance(1)) spend('Online course', between(500, 2000), paypal, 'Education');
      if (chance(3)) spend('Miscellaneous', between(50, 600), cash, 'Miscellaneous');
      if (day.month == 12 && chance(20)) {
        spend('Christmas gift', between(300, 1500), pick([gcash, credit]), 'Gift');
      }
      if ((day.month == 4 || day.month == 10) && d == 8) {
        spend('Trip', between(6000, 14000), credit, 'Travel');
      }
      if (chance(2)) income('Money gift', between(200, 2000), gcash, 'Gift');
      if (chance(1)) income('Refund', between(100, 900), maya, 'Refund');

      day = DateTime(day.year, day.month, day.day + 1);
    }

    await batch.commit(noResult: true);
  });

  DatabaseHelper.instance.notifyChanged();
  return count;
}

/// The "Testing" section of the Database screen.
class TestDataSection extends StatefulWidget {
  const TestDataSection({super.key});

  @override
  State<TestDataSection> createState() => _TestDataSectionState();
}

class _TestDataSectionState extends State<TestDataSection> {
  bool _busy = false;

  Future<void> _load() async {
    final ok = await showConfirmDialog(
      context,
      icon: Icons.science_outlined,
      title: 'Load test data',
      message: 'Adds sample accounts and about 2.5 years of transactions.',
      points: const [
        ConfirmPoint(
          Icons.upload_file_outlined,
          'Export first if you have real data. Sample rows mix with it.',
        ),
        ConfirmPoint(
          Icons.refresh,
          'Loading again replaces the earlier sample transactions.',
        ),
      ],
      confirmLabel: 'Load',
    );
    if (!ok || !mounted) return;

    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    String message;
    try {
      message = 'Added ${await loadTestData()} test transactions.';
    } catch (error) {
      debugPrint('Test data failed: $error');
      message = 'Couldn\'t load the test data.';
    }
    if (!mounted) return;
    setState(() => _busy = false);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppTheme.accentOf(context);
    final fg = accent.foreground;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.spaceMd,
        vertical: AppConstants.spaceSm,
      ),
      child: Material(
        color: accent.background,
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          iconColor: fg,
          textColor: fg,
          leading: const Icon(Icons.science_outlined),
          title: const Text('Load test data'),
          subtitle: const Text('Sample accounts and transactions'),
          trailing: _busy
              ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: fg),
                )
              : null,
          onTap: _busy ? null : _load,
        ),
      ),
    );
  }
}