import 'package:material_ui/material_ui.dart';

import '../store.dart';
import '../ui.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});
  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  int _days = 1; // 1 = today

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tomorrow = startOfDay(DateTime.now()).add(const Duration(days: 1));
    final sales = store.salesBetween(tomorrow.subtract(Duration(days: _days)), tomorrow);
    final total = sales.fold(0, (s, i) => s + i.total);
    final profit = sales.fold(0, (s, i) => s + i.profit);
    final credit = sales.fold(0, (s, i) => s + (i.due > 0 ? i.due : 0));

    // top items by revenue
    final top = <String, (double qty, int amount)>{};
    for (final l in sales.expand((i) => i.lines)) {
      final (q, a) = top[l.name] ?? (0.0, 0);
      top[l.name] = (q + l.qty, a + l.total);
    }
    final topList = top.entries.toList()..sort((a, b) => b.value.$2.compareTo(a.value.$2));

    // last 7 days chart
    final days = [for (var i = 6; i >= 0; i--) tomorrow.subtract(Duration(days: i + 1))];
    final perDay = [for (final d in days) store.salesBetween(d, d.add(const Duration(days: 1))).fold(0, (s, i) => s + i.total)];
    final maxDay = perDay.fold(1, (m, v) => v > m ? v : m);
    const wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 1, label: Text('Today')),
              ButtonSegment(value: 7, label: Text('7 days')),
              ButtonSegment(value: 30, label: Text('30 days')),
            ],
            selected: {_days},
            showSelectedIcon: false,
            onSelectionChanged: (s) => setState(() => _days = s.first),
          ),
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.45,
            children: [
              StatCard(label: 'Sales', value: rs(total), icon: Icons.payments_rounded),
              StatCard(label: 'Profit', value: rs(profit), icon: Icons.trending_up_rounded, color: profit >= 0 ? const Color(0xFF0891B2) : danger),
              StatCard(label: 'Bills', value: '${sales.length}', icon: Icons.receipt_long_rounded, color: const Color(0xFF7C3AED)),
              StatCard(label: 'Given on credit', value: rs(credit), icon: Icons.menu_book_rounded, color: danger),
            ],
          ),
          const SectionTitle('Last 7 days'),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
              child: SizedBox(
                height: 170,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < 7; i++)
                      Expanded(
                        child: Tooltip(
                          message: '${dateStr(days[i], time: false)}: ${rs(perDay[i])}',
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (perDay[i] > 0)
                                FittedBox(
                                  child: Text(_short(perDay[i]), style: TextStyle(fontSize: 10, color: cs.onSurfaceVariant)),
                                ),
                              const SizedBox(height: 4),
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 400),
                                height: 4 + 110 * perDay[i] / maxDay,
                                margin: const EdgeInsets.symmetric(horizontal: 6),
                                decoration: BoxDecoration(color: i == 6 ? brand : brand.withValues(alpha: .35), borderRadius: BorderRadius.circular(6)),
                              ),
                              const SizedBox(height: 6),
                              Text(wd[days[i].weekday - 1], style: TextStyle(fontSize: 11, fontWeight: i == 6 ? FontWeight.w800 : FontWeight.w500)),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SectionTitle('Top-selling items'),
          Card(
            child: topList.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text('No sales in this period', textAlign: TextAlign.center),
                  )
                : Column(
                    children: [
                      for (final (i, e) in topList.take(5).indexed)
                        ListTile(
                          leading: CircleAvatar(
                            radius: 16,
                            backgroundColor: cs.primaryContainer,
                            child: Text(
                              '${i + 1}',
                              style: TextStyle(color: cs.onPrimaryContainer, fontWeight: FontWeight.w800),
                            ),
                          ),
                          title: Text(e.key, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text('${qtyStr(e.value.$1)} sold'),
                          trailing: Text(rs(e.value.$2), style: const TextStyle(fontWeight: FontWeight.w700)),
                        ),
                    ],
                  ),
          ),
          SectionTitle('Low stock (${store.lowStock.length})'),
          Card(
            child: store.lowStock.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text('All items are well stocked 👍', textAlign: TextAlign.center),
                  )
                : Column(
                    children: [
                      for (final p in store.lowStock)
                        ListTile(
                          leading: Icon(Icons.warning_amber_rounded, color: p.qty <= 0 ? danger : warn),
                          title: Text(p.name),
                          subtitle: Text('Alert at ${qtyStr(p.lowAt)} ${p.unit}'),
                          trailing: Pill('${qtyStr(p.qty)} left', p.qty <= 0 ? danger : warn),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  String _short(int v) => v >= 100000 ? '${(v / 100000).toStringAsFixed(1)}L' : (v >= 1000 ? '${(v / 1000).toStringAsFixed(1)}k' : '$v');
}
