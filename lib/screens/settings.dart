import 'package:material_ui/material_ui.dart';

import '../store.dart';
import '../ui.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _form = GlobalKey<FormState>();
  final s = store.shop!;
  late final _name = TextEditingController(text: s.name),
      _owner = TextEditingController(text: s.owner),
      _phone = TextEditingController(text: s.phone),
      _address = TextEditingController(text: s.address),
      _tax = TextEditingController(text: qtyStr(s.taxRate));

  void _save() {
    if (!_form.currentState!.validate()) return;
    s
      ..name = _name.text.trim()
      ..owner = _owner.text.trim()
      ..phone = _phone.text.trim()
      ..address = _address.text.trim()
      ..taxRate = double.tryParse(_tax.text) ?? 0;
    store.save();
    FocusScope.of(context).unfocus();
    toast(context, 'Settings saved');
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget header(String t) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Text(
        t,
        style: TextStyle(fontWeight: FontWeight.w700, color: cs.primary),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          children: [
            header('Shop profile'),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Shop name', prefixIcon: Icon(Icons.storefront_outlined)),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _owner,
              decoration: const InputDecoration(labelText: 'Owner name', prefixIcon: Icon(Icons.person_outline_rounded)),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Phone (shown on invoice)', prefixIcon: Icon(Icons.phone_outlined)),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _address,
              decoration: const InputDecoration(labelText: 'Address (shown on invoice)', prefixIcon: Icon(Icons.place_outlined)),
            ),
            header('Billing'),
            TextFormField(
              controller: _tax,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [decimalOnly],
              decoration: const InputDecoration(labelText: 'Tax rate', suffixText: '%', helperText: 'Applied to every new bill. Use 0 for no tax.', prefixIcon: Icon(Icons.percent_rounded)),
              validator: (v) => (double.tryParse(v ?? '') ?? 0) > 100 ? 'Max 100%' : null,
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: _save, child: const Text('Save changes')),
          ],
        ),
      ),
    );
  }
}
