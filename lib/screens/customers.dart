import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../store.dart';
import '../ui.dart';

/// Add (c == null) or edit a customer. Returns the saved customer.
Future<Customer?> customerDialog(BuildContext context, [Customer? c]) async {
  final name = TextEditingController(text: c?.name), phone = TextEditingController(text: c?.phone);
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(c == null ? 'New customer' : 'Edit customer'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: name,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Name', prefixIcon: Icon(Icons.person_outline_rounded)),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Phone', hintText: '03xx xxxxxxx', prefixIcon: Icon(Icons.phone_outlined)),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: () {
            if (name.text.trim().isNotEmpty && phone.text.trim().isNotEmpty) Navigator.pop(ctx, true);
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );
  if (ok != true) return null;
  final saved = (c ?? Customer(name: ''))
    ..name = name.text.trim()
    ..phone = phone.text.trim();
  store.saveCustomer(saved);
  return saved;
}

/// Bottom sheet to choose (or add) a customer.
Future<Customer?> pickCustomer(BuildContext context) => showModalBottomSheet<Customer>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (ctx) {
    var q = '';
    return StatefulBuilder(
      builder: (ctx, setS) {
        final list = store.customers.where((c) => c.name.toLowerCase().contains(q) || c.phone.contains(q)).toList();
        return SizedBox(
          height: MediaQuery.sizeOf(ctx).height * .7,
          child: Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    onChanged: (v) => setS(() => q = v.trim().toLowerCase()),
                    decoration: const InputDecoration(hintText: 'Search customer', prefixIcon: Icon(Icons.search_rounded), isDense: true),
                  ),
                ),
                ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.person_add_alt_1_rounded)),
                  title: const Text('Add new customer', style: TextStyle(fontWeight: FontWeight.w700)),
                  onTap: () async {
                    final c = await customerDialog(ctx);
                    if (c != null && ctx.mounted) Navigator.pop(ctx, c);
                  },
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView(
                    children: [
                      for (final c in list)
                        ListTile(
                          leading: CircleAvatar(child: Text(c.name.characters.first.toUpperCase())),
                          title: Text(c.name),
                          subtitle: Text(c.phone.isEmpty ? 'No phone' : c.phone),
                          trailing: store.balance(c.id) > 0
                              ? Text(
                                  rs(store.balance(c.id)),
                                  style: const TextStyle(color: danger, fontWeight: FontWeight.w700),
                                )
                              : null,
                          onTap: () => Navigator.pop(ctx, c),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  },
);

// ---------------- Customers ----------------
class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});
  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final list = store.customers.where((c) => c.name.toLowerCase().contains(_q) || c.phone.contains(_q)).toList()..sort((a, b) => store.balance(b.id).compareTo(store.balance(a.id)));
      return Scaffold(
        appBar: AppBar(title: const Text('Customers & Khata')),
        floatingActionButton: FloatingActionButton.extended(onPressed: () => customerDialog(context), icon: const Icon(Icons.person_add_alt_1_rounded), label: const Text('Add customer')),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Card(
                color: danger.withValues(alpha: .08),
                child: ListTile(
                  leading: const Icon(Icons.account_balance_wallet_rounded, color: danger),
                  title: const Text('Total to collect'),
                  trailing: Text(
                    rs(store.totalReceivable),
                    style: const TextStyle(color: danger, fontSize: 20, fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                onChanged: (v) => setState(() => _q = v.trim().toLowerCase()),
                decoration: const InputDecoration(hintText: 'Search name or phone', prefixIcon: Icon(Icons.search_rounded), isDense: true),
              ),
            ),
            Expanded(
              child: list.isEmpty
                  ? const EmptyState(icon: Icons.people_alt_rounded, title: 'No customers yet', subtitle: 'Customers are added when you give credit, or tap Add customer.')
                  : ListView.separated(
                      padding: const EdgeInsets.only(bottom: 96),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const Divider(height: 1, indent: 72),
                      itemBuilder: (_, i) {
                        final c = list[i];
                        final bal = store.balance(c.id);
                        return ListTile(
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => KhataScreen(c))),
                          leading: CircleAvatar(
                            backgroundColor: (bal > 0 ? danger : brand).withValues(alpha: .12),
                            child: Text(
                              c.name.characters.first.toUpperCase(),
                              style: TextStyle(color: bal > 0 ? danger : brand, fontWeight: FontWeight.w800),
                            ),
                          ),
                          title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(c.phone.isEmpty ? 'No phone' : c.phone),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                rs(bal.abs()),
                                style: TextStyle(fontWeight: FontWeight.w800, color: bal > 0 ? danger : (bal < 0 ? brand : null)),
                              ),
                              Text(bal > 0 ? 'to collect' : (bal < 0 ? 'advance' : 'settled'), style: const TextStyle(fontSize: 11)),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      );
    },
  );
}

/// Pakistani local number (03xx…) to the international form WhatsApp needs (923xx…).
String waNumber(String phone) {
  var d = phone.replaceAll(RegExp(r'\D'), '');
  if (d.startsWith('00')) d = d.substring(2);
  if (d.startsWith('0')) d = '92${d.substring(1)}';
  return d;
}

Future<void> remindOnWhatsApp(BuildContext context, Customer c, int balance) async {
  if (c.phone.trim().isEmpty) return toast(context, "Add ${c.name}'s phone number first");
  final msg = 'Assalam o Alaikum ${c.name}, your balance at ${store.shop?.name ?? 'our shop'} is ${rs(balance)}. Please pay at your earliest. Thank you!';
  final ok = await launchUrl(Uri.parse('https://wa.me/${waNumber(c.phone)}?text=${Uri.encodeComponent(msg)}'), mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) toast(context, 'Could not open WhatsApp');
}

// ---------------- Khata ----------------
class KhataScreen extends StatelessWidget {
  final Customer c;
  const KhataScreen(this.c, {super.key});

  Future<void> _entry(BuildContext context, bool gave) async {
    final amt = TextEditingController(), note = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(gave ? 'I gave' : 'I got'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amt,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [digitsOnly],
              decoration: const InputDecoration(labelText: 'Amount', prefixText: 'Rs '),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: note,
              decoration: const InputDecoration(labelText: 'Note (optional)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: gave ? danger : brand, minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    final a = int.tryParse(amt.text) ?? 0;
    if (ok != true || a <= 0) return;
    store.addEntry(c.id, gave ? a : -a, note.text.trim().isEmpty ? (gave ? 'I gave' : 'I got') : note.text.trim());
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final bal = store.balance(c.id);
      final list = store.entriesOf(c.id);
      final cs = Theme.of(context).colorScheme;
      return Scaffold(
        appBar: AppBar(
          title: Text(c.name),
          actions: [
            PopupMenuButton(
              itemBuilder: (_) => [
                PopupMenuItem(onTap: () => customerDialog(context, c), child: const Text('Edit customer')),
                PopupMenuItem(
                  onTap: () async {
                    if (bal != 0) return toast(context, 'Settle the balance before deleting');
                    if (await confirm(context, 'Delete ${c.name}?', 'Their khata history will be removed.', ok: 'Delete', destructive: true) && context.mounted) {
                      store.deleteCustomer(c);
                      Navigator.pop(context);
                    }
                  },
                  child: const Text('Delete customer', style: TextStyle(color: danger)),
                ),
              ],
            ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: (bal > 0 ? danger : brand).withValues(alpha: .1), borderRadius: BorderRadius.circular(20)),
                child: Column(
                  children: [
                    Text(bal > 0 ? 'You will get' : (bal < 0 ? 'Advance paid' : 'All settled'), style: TextStyle(color: cs.onSurfaceVariant)),
                    const SizedBox(height: 4),
                    Text(
                      rs(bal.abs()),
                      style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: bal > 0 ? danger : brand),
                    ),
                    if (bal > 0) ...[
                      const SizedBox(height: 10),
                      OutlinedButton.icon(onPressed: () => remindOnWhatsApp(context, c, bal), icon: const Icon(Icons.chat_rounded), label: const Text('Remind on WhatsApp')),
                    ],
                  ],
                ),
              ),
            ),
            Expanded(
              child: list.isEmpty
                  ? const EmptyState(icon: Icons.menu_book_rounded, title: 'No entries yet')
                  : ListView.separated(
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const Divider(height: 1, indent: 16, endIndent: 16),
                      itemBuilder: (_, i) {
                        final e = list[i];
                        final gave = e.amount > 0;
                        return ListTile(
                          leading: Icon(gave ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded, color: gave ? danger : brand),
                          title: Text(e.note, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(dateStr(e.date)),
                          trailing: Text(
                            '${gave ? '+' : '-'} ${rs(e.amount.abs())}',
                            style: TextStyle(fontWeight: FontWeight.w800, color: gave ? danger : brand),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: danger),
                    onPressed: () => _entry(context, true),
                    child: const Text('I gave'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(onPressed: () => _entry(context, false), child: const Text('I got')),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
