import 'package:material_ui/material_ui.dart';

import '../store.dart';
import '../ui.dart';
import '../voice.dart';
import 'customers.dart';
import 'invoice.dart';

class BillingScreen extends StatefulWidget {
  const BillingScreen({super.key});
  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen> {
  final _search = TextEditingController();
  final _cart = <Line>[];
  int _discount = 0;

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {})); // also catches voice input
  }

  int get _subtotal => _cart.fold(0, (s, l) => s + l.total);
  double get _taxRate => store.shop?.taxRate ?? 0;
  int get _tax => ((_subtotal - _discount) * _taxRate / 100).round();
  int get _total => _subtotal - _discount + _tax;

  /// Sets a line's quantity, refusing more than is in stock.
  void _setQty(Product p, double qty) {
    final i = _cart.indexWhere((l) => l.productId == p.id);
    if (qty > p.qty) {
      toast(context, p.qty <= 0 ? '${p.name} is out of stock — add stock first' : 'Only ${qtyStr(p.qty)} ${p.unit} of ${p.name} in stock');
      return;
    }
    setState(() {
      if (qty <= 0) {
        if (i >= 0) _cart.removeAt(i);
      } else if (i >= 0) {
        _cart[i].qty = qty;
      } else {
        _cart.add(Line(productId: p.id, name: p.name, qty: qty, price: p.sell, cost: p.buy));
      }
      if (_discount > _subtotal) _discount = _subtotal;
    });
  }

  double _qtyOf(Product p) => _cart.where((l) => l.productId == p.id).firstOrNull?.qty ?? 0;

  void _add(Product p) {
    _setQty(p, _qtyOf(p) + 1);
    _search.clear();
    FocusScope.of(context).unfocus();
  }

  Future<void> _editQty(Product p, Line l) async {
    final c = TextEditingController(text: qtyStr(l.qty));
    final v = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.name),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [decimalOnly],
          decoration: InputDecoration(labelText: 'Quantity', suffixText: p.unit, helperText: 'In stock: ${qtyStr(p.qty)}'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.pop(ctx, double.tryParse(c.text)),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    if (v != null) _setQty(p, v);
  }

  Future<void> _editDiscount() async {
    final c = TextEditingController(text: _discount == 0 ? '' : '$_discount');
    final v = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Discount'),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [digitsOnly],
          decoration: InputDecoration(prefixText: 'Rs ', helperText: 'Max ${rs(_subtotal)}'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.pop(ctx, int.tryParse(c.text) ?? 0),
            child: const Text('Apply'),
          ),
        ],
      ),
    );
    if (v != null) setState(() => _discount = v.clamp(0, _subtotal));
  }

  Future<void> _checkout() async {
    final inv = await showModalBottomSheet<Invoice>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _CheckoutSheet(lines: _cart, discount: _discount, total: _total),
    );
    if (inv != null && mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => InvoiceScreen(inv, fresh: true)));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return PopScope(
      canPop: _cart.isEmpty,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop && await confirm(context, 'Discard bill?', 'Items in this bill will be removed.', ok: 'Discard', destructive: true) && context.mounted) {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('New Bill')),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: TextField(
                controller: _search,
                decoration: InputDecoration(
                  hintText: 'Search item name or code',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _search.text.isEmpty ? MicButton(_search) : IconButton(icon: const Icon(Icons.close_rounded), onPressed: _search.clear),
                ),
              ),
            ),
            Expanded(child: _search.text.trim().isEmpty ? _cartView(cs) : _results()),
            if (_cart.isNotEmpty) _summary(cs),
          ],
        ),
      ),
    );
  }

  Widget _results() {
    final q = _search.text.trim().toLowerCase();
    final list = store.products.where((p) => p.matches(q)).toList();
    if (list.isEmpty) return const EmptyState(icon: Icons.search_off_rounded, title: 'No product found');
    return ListView.builder(
      itemCount: list.length,
      itemBuilder: (_, i) {
        final p = list[i];
        return ListTile(
          onTap: () => _add(p),
          title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text('${rs(p.sell)} / ${p.unit}  ·  ${qtyStr(p.qty)} in stock', style: TextStyle(color: p.qty <= 0 ? danger : null)),
          trailing: const Icon(Icons.add_circle_rounded, color: brand, size: 30),
        );
      },
    );
  }

  Widget _cartView(ColorScheme cs) {
    if (_cart.isEmpty) {
      return EmptyState(icon: Icons.shopping_basket_rounded, title: 'Bill is empty', subtitle: store.products.isEmpty ? 'Add products first from the Stock tab.' : 'Search items to add them.');
    }
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 4),
      itemCount: _cart.length,
      separatorBuilder: (_, _) => const Divider(height: 1, indent: 16, endIndent: 16),
      itemBuilder: (_, i) {
        final l = _cart[i];
        final p = store.productById(l.productId)!;
        return Dismissible(
          key: ValueKey(l.productId),
          direction: DismissDirection.endToStart,
          background: Container(
            color: danger,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 24),
            child: const Icon(Icons.delete_rounded, color: Colors.white),
          ),
          onDismissed: (_) => setState(() {
            _cart.removeAt(i);
            if (_discount > _subtotal) _discount = _subtotal;
          }),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text('${rs(l.price)} × ${qtyStr(l.qty)} = ${rs(l.total)}', style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13)),
                    ],
                  ),
                ),
                IconButton.outlined(visualDensity: VisualDensity.compact, onPressed: () => _setQty(p, l.qty - 1 < 0 ? 0 : l.qty - 1), icon: const Icon(Icons.remove_rounded, size: 18)),
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => _editQty(p, l),
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 44),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                    child: Text(
                      qtyStr(l.qty),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                    ),
                  ),
                ),
                IconButton.filledTonal(visualDensity: VisualDensity.compact, onPressed: () => _setQty(p, l.qty + 1), icon: const Icon(Icons.add_rounded, size: 18)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _summary(ColorScheme cs) {
    Widget row(String a, String b, {VoidCallback? onTap, bool bold = false}) => InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Text(
              a,
              style: TextStyle(fontSize: bold ? 18 : 14, fontWeight: bold ? FontWeight.w800 : FontWeight.w500, color: onTap != null ? cs.primary : null),
            ),
            if (onTap != null) Icon(Icons.edit_rounded, size: 14, color: cs.primary),
            const Spacer(),
            Text(
              b,
              style: TextStyle(fontSize: bold ? 20 : 14, fontWeight: bold ? FontWeight.w900 : FontWeight.w600),
            ),
          ],
        ),
      ),
    );
    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .08), blurRadius: 16, offset: const Offset(0, -4))],
      ),
      padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + MediaQuery.paddingOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          row('Subtotal', rs(_subtotal)),
          row('Discount ', _discount == 0 ? 'Add' : '- ${rs(_discount)}', onTap: _editDiscount),
          if (_taxRate > 0) row('Tax (${qtyStr(_taxRate)}%)', rs(_tax)),
          const Divider(),
          row('Total', rs(_total), bold: true),
          const SizedBox(height: 12),
          FilledButton.icon(onPressed: _checkout, icon: const Icon(Icons.receipt_long_rounded), label: const Text('Generate Invoice')),
        ],
      ),
    );
  }
}

class _CheckoutSheet extends StatefulWidget {
  final List<Line> lines;
  final int discount, total;
  const _CheckoutSheet({required this.lines, required this.discount, required this.total});
  @override
  State<_CheckoutSheet> createState() => _CheckoutSheetState();
}

class _CheckoutSheetState extends State<_CheckoutSheet> {
  String _method = 'Cash';
  Customer? _customer;
  final _paid = TextEditingController();

  bool get _full => _method != 'Khata';
  int get _paidAmt => _full ? widget.total : (int.tryParse(_paid.text) ?? 0).clamp(0, widget.total);

  void _done() {
    if (!_full && _customer == null) return toast(context, 'Pick a customer to add the balance to their khata');
    final inv = store.checkout(lines: widget.lines, discount: widget.discount, paid: _paidAmt, customer: _customer, method: _method);
    Navigator.pop(context, inv);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final due = widget.total - _paidAmt;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom + MediaQuery.paddingOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Total ${rs(widget.total)}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 14),
          const Text('Payment', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'Cash', label: Text('Cash'), icon: Icon(Icons.payments_rounded)),
              ButtonSegment(value: 'Card', label: Text('Card'), icon: Icon(Icons.credit_card_rounded)),
              ButtonSegment(value: 'Khata', label: Text('Khata'), icon: Icon(Icons.menu_book_rounded)),
            ],
            selected: {_method},
            onSelectionChanged: (s) => setState(() => _method = s.first),
          ),
          const SizedBox(height: 14),
          Card(
            child: ListTile(
              leading: Icon(Icons.person_rounded, color: cs.primary),
              title: Text(_customer?.name ?? 'Walk-in customer', style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(_customer == null ? (_full ? 'Optional — tap to choose' : 'Required for credit') : (_customer!.phone.isEmpty ? 'No phone' : _customer!.phone)),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () async {
                final c = await pickCustomer(context);
                if (c != null) setState(() => _customer = c);
              },
            ),
          ),
          if (!_full) ...[
            const SizedBox(height: 14),
            TextField(
              controller: _paid,
              keyboardType: TextInputType.number,
              inputFormatters: [digitsOnly],
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(labelText: 'Amount received now', hintText: '0', prefixText: 'Rs '),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: danger.withValues(alpha: .1), borderRadius: BorderRadius.circular(12)),
              child: Text(
                '${rs(due)} will be added to ${_customer?.name ?? 'the customer'}\'s khata',
                style: const TextStyle(color: danger, fontWeight: FontWeight.w600),
              ),
            ),
          ],
          const SizedBox(height: 18),
          FilledButton(onPressed: _done, child: Text(_full ? 'Confirm · ${rs(widget.total)} by $_method' : 'Confirm · ${rs(due)} on khata')),
        ],
      ),
    );
  }
}
