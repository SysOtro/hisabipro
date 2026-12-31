import 'package:material_ui/material_ui.dart';

import '../store.dart';
import '../ui.dart';
import 'billing.dart';

class InvoiceScreen extends StatefulWidget {
  final Invoice inv;
  final bool fresh;
  const InvoiceScreen(this.inv, {super.key, this.fresh = false});
  @override
  State<InvoiceScreen> createState() => _InvoiceScreenState();
}

class _InvoiceScreenState extends State<InvoiceScreen> {
  Invoice get inv => widget.inv;

  Future<void> _return() async {
    if (!await confirm(
      context,
      'Return bill #${inv.no}?',
      'All items go back into stock${inv.due > 0 ? ' and ${rs(inv.due)} is removed from ${inv.customerName}\'s khata' : ''}. Refund any cash paid by hand.',
      ok: 'Return bill',
      destructive: true,
    )) {
      return;
    }
    setState(() => store.returnInvoice(inv));
    if (mounted) toast(context, 'Bill returned, stock restored');
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final s = store.shop;
    final (label, color) = inv.returned ? ('Returned', Colors.grey) : (inv.due > 0 ? ('Credit', danger) : ('Paid', brand));
    Widget row(String a, String b, {bool bold = false, Color? c}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(
            a,
            style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w500, fontSize: bold ? 17 : 14, color: c),
          ),
          const Spacer(),
          Text(
            b,
            style: TextStyle(fontWeight: bold ? FontWeight.w900 : FontWeight.w600, fontSize: bold ? 18 : 14, color: c),
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text('Invoice #${inv.no}'),
        actions: [
          if (!inv.returned)
            PopupMenuButton(
              itemBuilder: (_) => [
                PopupMenuItem(
                  onTap: _return,
                  child: const ListTile(leading: Icon(Icons.undo_rounded), title: Text('Return bill'), contentPadding: EdgeInsets.zero),
                ),
              ],
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.fresh)
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: brand.withValues(alpha: .1), borderRadius: BorderRadius.circular(14)),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_rounded, color: brand, size: 28),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(inv.due > 0 ? 'Bill saved. ${rs(inv.due)} added to ${inv.customerName}\'s khata.' : 'Bill saved. Stock updated.', style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    s?.name ?? '',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                  ),
                  if ((s?.address ?? '').isNotEmpty)
                    Text(
                      s!.address,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: cs.onSurfaceVariant),
                    ),
                  if ((s?.phone ?? '').isNotEmpty)
                    Text(
                      s!.phone,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: cs.onSurfaceVariant),
                    ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text('${inv.customerName}\n${dateStr(inv.date)}', style: TextStyle(color: cs.onSurfaceVariant, height: 1.4)),
                      ),
                      Pill(label, color),
                    ],
                  ),
                  const Divider(height: 28),
                  for (final l in inv.lines)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text('${l.name} × ${qtyStr(l.qty)}', style: const TextStyle(fontWeight: FontWeight.w500)),
                          ),
                          Text(rs(l.total), style: const TextStyle(fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  const Divider(height: 24),
                  row('Subtotal', rs(inv.subtotal)),
                  if (inv.discount > 0) row('Discount', '- ${rs(inv.discount)}'),
                  if (inv.tax > 0) row('Tax (${qtyStr(inv.taxRate)}%)', rs(inv.tax)),
                  row('Total', rs(inv.total), bold: true),
                  row('Paid (${inv.method})', rs(inv.paid)),
                  if (inv.due > 0) row('Balance (credit)', rs(inv.due), bold: true, c: danger),
                ],
              ),
            ),
          ),
          if (widget.fresh) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const BillingScreen())),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Next bill'),
            ),
          ],
        ],
      ),
    );
  }
}
