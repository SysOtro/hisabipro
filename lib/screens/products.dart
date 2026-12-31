import 'package:material_ui/material_ui.dart';

import '../store.dart';
import '../ui.dart';
import '../voice.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});
  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final _search = TextEditingController();
  bool _lowOnly = false;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([store, _search]),
    builder: (context, _) {
      final q = _search.text.trim().toLowerCase();
      final list = store.products.where((p) => (!_lowOnly || p.isLow) && (q.isEmpty || p.matches(q))).toList();
      final stockValue = store.products.fold(0.0, (s, p) => s + p.buy * (p.qty > 0 ? p.qty : 0));
      return Scaffold(
        appBar: AppBar(title: const Text('Products & Stock')),
        floatingActionButton: FloatingActionButton.extended(onPressed: () => openProductForm(context), icon: const Icon(Icons.add_rounded), label: const Text('Add product')),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: TextField(
                controller: _search,
                decoration: InputDecoration(
                  hintText: 'Search name or barcode',
                  prefixIcon: const Icon(Icons.search_rounded),
                  isDense: true,
                  suffixIcon: q.isEmpty ? MicButton(_search) : IconButton(icon: const Icon(Icons.close_rounded), onPressed: _search.clear),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  ChoiceChip(label: Text('All (${store.products.length})'), selected: !_lowOnly, onSelected: (_) => setState(() => _lowOnly = false)),
                  const SizedBox(width: 8),
                  ChoiceChip(label: Text('Low stock (${store.lowStock.length})'), selected: _lowOnly, onSelected: (_) => setState(() => _lowOnly = true)),
                  const Spacer(),
                  Text('Value ${rs(stockValue)}', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Expanded(
              child: list.isEmpty
                  ? EmptyState(
                      icon: Icons.inventory_2_rounded,
                      title: store.products.isEmpty ? 'No products yet' : 'Nothing matches',
                      subtitle: store.products.isEmpty ? 'Add products once — stock updates automatically on every sale.' : '',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.only(bottom: 96),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const Divider(height: 1, indent: 72),
                      itemBuilder: (_, i) => _ProductTile(list[i]),
                    ),
            ),
          ],
        ),
      );
    },
  );
}

class _ProductTile extends StatelessWidget {
  final Product p;
  const _ProductTile(this.p);
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = p.qty <= 0 ? danger : (p.isLow ? warn : brand);
    return ListTile(
      onTap: () => openProductForm(context, product: p),
      leading: CircleAvatar(
        backgroundColor: cs.primaryContainer,
        child: Text(
          p.name.characters.first.toUpperCase(),
          style: TextStyle(color: cs.onPrimaryContainer, fontWeight: FontWeight.w800),
        ),
      ),
      title: Text(
        p.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text('${rs(p.sell)} / ${p.unit}${p.barcode.isEmpty ? '' : '  ·  ${p.barcode}'}', maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Pill('${qtyStr(p.qty)} ${p.unit}', color),
          IconButton(tooltip: 'Add stock', icon: const Icon(Icons.add_box_outlined), onPressed: () => restockDialog(context, p)),
        ],
      ),
    );
  }
}

Future<void> openProductForm(BuildContext context, {Product? product, String? barcode}) => Navigator.push(
  context,
  MaterialPageRoute(
    builder: (_) => ProductForm(product: product, barcode: barcode),
  ),
);

/// Purchase: stock coming in.
Future<void> restockDialog(BuildContext context, Product p) async {
  final qty = TextEditingController(), buy = TextEditingController(text: '${p.buy}');
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text('Add stock · ${p.name}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('In stock: ${qtyStr(p.qty)} ${p.unit}'),
          const SizedBox(height: 16),
          TextField(
            controller: qty,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [decimalOnly],
            decoration: InputDecoration(labelText: 'Quantity received', suffixText: p.unit),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: buy,
            keyboardType: TextInputType.number,
            inputFormatters: [digitsOnly],
            decoration: const InputDecoration(labelText: 'Buy price (per unit)', prefixText: 'Rs '),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: () => Navigator.pop(c, true),
          child: const Text('Add'),
        ),
      ],
    ),
  );
  final q = double.tryParse(qty.text) ?? 0;
  if (ok != true || q <= 0) return;
  store.restock(p, q, buy: int.tryParse(buy.text));
  if (context.mounted) toast(context, 'Added ${qtyStr(q)} ${p.unit} to ${p.name}');
}

// ---------------- Add / Edit product ----------------
class ProductForm extends StatefulWidget {
  final Product? product;
  final String? barcode;
  const ProductForm({super.key, this.product, this.barcode});
  @override
  State<ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<ProductForm> {
  static const units = ['pcs', 'kg', 'g', 'ltr', 'ml', 'pack', 'dozen', 'box'];
  final _form = GlobalKey<FormState>();
  late final p = widget.product;
  late final _name = TextEditingController(text: p?.name);
  late final _urdu = TextEditingController(text: p?.urdu);
  late final _barcode = TextEditingController(text: p?.barcode ?? widget.barcode);
  late final _buy = TextEditingController(text: p == null ? '' : '${p!.buy}');
  late final _sell = TextEditingController(text: p == null ? '' : '${p!.sell}');
  late final _qty = TextEditingController(text: p == null ? '' : qtyStr(p!.qty));
  late final _low = TextEditingController(text: qtyStr(p?.lowAt ?? 5));
  late String _unit = p?.unit ?? 'pcs';

  void _save() {
    if (!_form.currentState!.validate()) return;
    final prod = p ?? Product(name: '', buy: 0, sell: 0);
    prod
      ..name = _name.text.trim()
      ..urdu = _urdu.text.trim()
      ..barcode = _barcode.text.trim()
      ..unit = _unit
      ..buy = int.tryParse(_buy.text) ?? 0
      ..sell = int.parse(_sell.text)
      ..qty = double.tryParse(_qty.text) ?? 0
      ..lowAt = double.tryParse(_low.text) ?? 0;
    store.saveProduct(prod);
    Navigator.pop(context);
    toast(context, p == null ? 'Product added' : 'Product updated');
  }

  @override
  Widget build(BuildContext context) {
    final margin = (int.tryParse(_sell.text) ?? 0) - (int.tryParse(_buy.text) ?? 0);
    return Scaffold(
      appBar: AppBar(
        title: Text(p == null ? 'Add product' : 'Edit product'),
        actions: [
          if (p != null)
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline_rounded, color: danger),
              onPressed: () async {
                if (await confirm(context, 'Delete ${p!.name}?', 'Old bills keep their copy of this item.', ok: 'Delete', destructive: true) && context.mounted) {
                  store.deleteProduct(p!);
                  Navigator.pop(context);
                }
              },
            ),
        ],
      ),
      body: Form(
        key: _form,
        onChanged: () => setState(() {}),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: 'Product name', prefixIcon: const Icon(Icons.label_outline_rounded), suffixIcon: MicButton(_name)),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _urdu,
              textDirection: TextDirection.rtl,
              decoration: InputDecoration(labelText: 'Urdu name (optional)', hintText: 'چینی', prefixIcon: const Icon(Icons.translate_rounded), suffixIcon: MicButton(_urdu)),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _barcode,
              decoration: const InputDecoration(labelText: 'SKU / Code (optional)', prefixIcon: Icon(Icons.qr_code_rounded)),
              validator: (v) {
                final other = store.byBarcode(v ?? '');
                return other != null && other != p ? 'Already used by ${other.name}' : null;
              },
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _buy,
                    keyboardType: TextInputType.number,
                    inputFormatters: [digitsOnly],
                    decoration: const InputDecoration(labelText: 'Buy price', prefixText: 'Rs '),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _sell,
                    keyboardType: TextInputType.number,
                    inputFormatters: [digitsOnly],
                    decoration: const InputDecoration(labelText: 'Sell price', prefixText: 'Rs '),
                    validator: (v) => (int.tryParse(v ?? '') ?? 0) <= 0 ? 'Required' : null,
                  ),
                ),
              ],
            ),
            if (_sell.text.isNotEmpty && _buy.text.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8, left: 4),
                child: Text(
                  margin >= 0 ? 'Profit ${rs(margin)} per $_unit' : 'Selling below cost (${rs(margin)} per $_unit)',
                  style: TextStyle(color: margin >= 0 ? brand : danger, fontWeight: FontWeight.w600),
                ),
              ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _unit,
              decoration: const InputDecoration(labelText: 'Unit', prefixIcon: Icon(Icons.straighten_rounded)),
              items: [for (final u in units) DropdownMenuItem(value: u, child: Text(u))],
              onChanged: (v) => setState(() => _unit = v!),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _qty,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [decimalOnly],
                    decoration: InputDecoration(labelText: p == null ? 'Opening stock' : 'Current stock', suffixText: _unit),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _low,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [decimalOnly],
                    decoration: InputDecoration(labelText: 'Low-stock alert at', suffixText: _unit),
                  ),
                ),
              ],
            ),
            if (p != null) ...[
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: () async {
                  await restockDialog(context, p!);
                  setState(() => _qty.text = qtyStr(p!.qty));
                },
                icon: const Icon(Icons.add_box_outlined),
                label: const Text('Add stock (purchase)'),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(onPressed: _save, child: Text(p == null ? 'Save product' : 'Save changes')),
          ],
        ),
      ),
    );
  }
}
