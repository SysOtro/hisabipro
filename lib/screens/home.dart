import 'package:material_ui/material_ui.dart';

import '../store.dart';
import '../ui.dart';
import 'auth.dart';
import 'billing.dart';
import 'customers.dart';
import 'invoice.dart';
import 'products.dart';
import 'reports.dart';
import 'settings.dart';

void push(BuildContext context, Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final low = store.lowStock.length;
      // Android back on another tab returns to Home before leaving the app
      return PopScope(
        canPop: _tab == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) setState(() => _tab = 0);
        },
        child: Scaffold(
          // tabs are non-const on purpose so they rebuild when the store changes
          body: IndexedStack(
            index: _tab,
            children: [
              _Dashboard(onTab: (i) => setState(() => _tab = i)),
              _BillsTab(),
              ProductsScreen(),
              _MoreTab(),
            ],
          ),
          floatingActionButton: _tab < 2
              ? FloatingActionButton.extended(onPressed: () => push(context, const BillingScreen()), icon: const Icon(Icons.add_shopping_cart_rounded), label: const Text('New Bill'))
              : null,
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: [
              const NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Home'),
              const NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long_rounded), label: 'Bills'),
              NavigationDestination(
                icon: Badge(isLabelVisible: low > 0, label: Text('$low'), child: const Icon(Icons.inventory_2_outlined)),
                selectedIcon: const Icon(Icons.inventory_2_rounded),
                label: 'Stock',
              ),
              const NavigationDestination(icon: Icon(Icons.grid_view_outlined), selectedIcon: Icon(Icons.grid_view_rounded), label: 'More'),
            ],
          ),
        ),
      );
    },
  );
}

// ---------------- Dashboard ----------------
class _Dashboard extends StatelessWidget {
  final ValueChanged<int> onTab;
  const _Dashboard({required this.onTab});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final today = startOfDay(DateTime.now());
    final sales = store.salesBetween(today, today.add(const Duration(days: 1)));
    final total = sales.fold(0, (s, i) => s + i.total);
    final profit = sales.fold(0, (s, i) => s + i.profit);
    final low = store.lowStock;
    final hour = DateTime.now().hour;
    final greet = hour < 12 ? 'Good morning' : (hour < 17 ? 'Good afternoon' : 'Good evening');

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        children: [
          Row(
            children: [
              const Logo(size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$greet, ${store.shop?.owner.split(' ').first ?? ''}', style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13)),
                    Text(
                      store.shop?.name ?? 'HisabiPRO',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(onPressed: () => push(context, const SettingsScreen()), icon: const Icon(Icons.settings_outlined)),
            ],
          ),
          const SizedBox(height: 16),
          // hero card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(colors: [Color(0xFF16A34A), Color(0xFF14532D)], begin: Alignment.topLeft, end: Alignment.bottomRight),
              boxShadow: [BoxShadow(color: brand.withValues(alpha: .3), blurRadius: 20, offset: const Offset(0, 8))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Sales today · ${dateStr(DateTime.now(), time: false)}', style: const TextStyle(color: Color(0xFFBBF7D0), fontSize: 13)),
                const SizedBox(height: 6),
                FittedBox(
                  child: Text(
                    rs(total),
                    style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w900),
                  ),
                ),
                const SizedBox(height: 16),
                Row(children: [_heroStat('Profit', rs(profit)), _heroStat('Bills', '${sales.length}'), _heroStat('To collect', rs(store.totalReceivable))]),
              ],
            ),
          ),
          if (low.isNotEmpty) ...[
            const SizedBox(height: 14),
            Material(
              color: warn.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(14),
              child: ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: warn.withValues(alpha: .5)),
                ),
                leading: const Icon(Icons.warning_amber_rounded, color: warn),
                title: Text('${low.length} item${low.length == 1 ? '' : 's'} low on stock', style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(low.take(3).map((p) => p.name).join(', '), maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => onTab(2),
              ),
            ),
          ],
          const SectionTitle('Quick actions'),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: .82,
            children: [
              _Action(Icons.point_of_sale_rounded, 'New Bill', const Color(0xFF16A34A), () => push(context, const BillingScreen())),
              _Action(Icons.inventory_2_rounded, 'Products', const Color(0xFF2563EB), () => onTab(2)),
              _Action(Icons.menu_book_rounded, 'Khata', const Color(0xFFDC2626), () => push(context, const CustomersScreen())),
              _Action(Icons.insights_rounded, 'Reports', const Color(0xFF7C3AED), () => push(context, const ReportsScreen())),
            ],
          ),
          SectionTitle(
            'Recent bills',
            trailing: store.invoices.isEmpty ? null : TextButton(onPressed: () => onTab(1), child: const Text('See all')),
          ),
          if (store.invoices.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: EmptyState(icon: Icons.receipt_long_rounded, title: 'No bills yet', subtitle: 'Add products, then tap New Bill to make your first sale.'),
              ),
            )
          else
            Card(child: Column(children: [for (final inv in store.invoices.take(5)) InvoiceTile(inv)])),
        ],
      ),
    );
  }

  Widget _heroStat(String label, String value) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Color(0xFFBBF7D0), fontSize: 12)),
        FittedBox(
          child: Text(
            value,
            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
}

class _Action extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _Action(this.icon, this.label, this.color, this.onTap);
  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: color.withValues(alpha: .12), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    ),
  );
}

class InvoiceTile extends StatelessWidget {
  final Invoice inv;
  const InvoiceTile(this.inv, {super.key});
  @override
  Widget build(BuildContext context) {
    final (label, color) = inv.returned ? ('Returned', Colors.grey) : (inv.due > 0 ? ('Credit', danger) : ('Paid', brand));
    return ListTile(
      onTap: () => push(context, InvoiceScreen(inv)),
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: .12),
        child: Icon(Icons.receipt_rounded, color: color, size: 20),
      ),
      title: Text(
        '#${inv.no} · ${inv.customerName}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text('${dateStr(inv.date)} · ${inv.lines.length} item${inv.lines.length == 1 ? '' : 's'}'),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            rs(inv.total),
            style: TextStyle(fontWeight: FontWeight.w700, decoration: inv.returned ? TextDecoration.lineThrough : null),
          ),
          const SizedBox(height: 4),
          Pill(label, color),
        ],
      ),
    );
  }
}

// ---------------- Bills ----------------
class _BillsTab extends StatefulWidget {
  const _BillsTab();
  @override
  State<_BillsTab> createState() => _BillsTabState();
}

class _BillsTabState extends State<_BillsTab> {
  String _q = '';
  int _filter = 0; // 0 all, 1 credit, 2 returned

  @override
  Widget build(BuildContext context) {
    final q = _q.toLowerCase();
    final list = store.invoices.where((i) {
      if (_filter == 1 && (i.due <= 0 || i.returned)) return false;
      if (_filter == 2 && !i.returned) return false;
      return q.isEmpty || '${i.no}' == q.replaceAll('#', '') || i.customerName.toLowerCase().contains(q);
    }).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Bills')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _q = v.trim()),
              decoration: const InputDecoration(hintText: 'Search bill # or customer', prefixIcon: Icon(Icons.search_rounded), isDense: true),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                for (final (i, l) in [(0, 'All'), (1, 'Credit'), (2, 'Returned')])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(label: Text(l), selected: _filter == i, onSelected: (_) => setState(() => _filter = i)),
                  ),
              ],
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? const EmptyState(icon: Icons.receipt_long_rounded, title: 'No bills found')
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: 96),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const Divider(height: 1, indent: 72),
                    itemBuilder: (_, i) => InvoiceTile(list[i]),
                  ),
          ),
        ],
      ),
    );
  }
}

// ---------------- More ----------------
class _MoreTab extends StatelessWidget {
  const _MoreTab();
  @override
  Widget build(BuildContext context) {
    final s = store.shop;
    Widget tile(IconData icon, Color c, String title, String sub, VoidCallback onTap) => ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: c.withValues(alpha: .12), borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, color: c),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(sub),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(14),
              leading: const Logo(size: 48),
              title: Text(s?.name ?? '', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
              subtitle: Text('${s?.owner ?? ''}\n${s?.email ?? ''}'),
              isThreeLine: true,
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                tile(Icons.people_alt_rounded, const Color(0xFFDC2626), 'Customers & Khata', 'Credit, payments and reminders', () => push(context, const CustomersScreen())),
                tile(Icons.insights_rounded, const Color(0xFF7C3AED), 'Reports', 'Sales, profit, top items, low stock', () => push(context, const ReportsScreen())),
                tile(Icons.settings_rounded, const Color(0xFF0891B2), 'Settings', 'Shop details and tax', () => push(context, const SettingsScreen())),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.logout_rounded, color: danger),
              title: const Text(
                'Log out',
                style: TextStyle(color: danger, fontWeight: FontWeight.w600),
              ),
              onTap: () async {
                if (await confirm(context, 'Log out?', 'Your data stays saved on this phone.', ok: 'Log out') && context.mounted) {
                  store.logout();
                  Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
                }
              },
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: Text('HisabiPRO v1.0 · Offline-first', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}
