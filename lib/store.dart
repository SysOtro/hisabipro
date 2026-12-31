import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'demo.dart';

String newId() => DateTime.now().microsecondsSinceEpoch.toString();
String hashPass(String p) => sha256.convert(utf8.encode('hisabipro:$p')).toString();

class Shop {
  String name, owner, email, phone, address, passHash;
  double taxRate;
  Shop({required this.name, required this.owner, required this.email, this.phone = '', this.address = '', required this.passHash, this.taxRate = 0});
  Map<String, dynamic> toJson() => {'name': name, 'owner': owner, 'email': email, 'phone': phone, 'address': address, 'passHash': passHash, 'taxRate': taxRate};
  factory Shop.fromJson(Map j) =>
      Shop(name: j['name'], owner: j['owner'], email: j['email'], phone: j['phone'] ?? '', address: j['address'] ?? '', passHash: j['passHash'], taxRate: (j['taxRate'] as num).toDouble());
}

class Product {
  /// [urdu] is an optional Urdu name so Urdu voice search finds the item.
  String id, name, urdu, barcode, unit;
  int buy, sell;
  double qty, lowAt;
  Product({String? id, required this.name, this.urdu = '', this.barcode = '', this.unit = 'pcs', required this.buy, required this.sell, this.qty = 0, this.lowAt = 5}) : id = id ?? newId();
  bool get isLow => qty <= lowAt;
  bool matches(String q) => name.toLowerCase().contains(q) || urdu.contains(q) || barcode.contains(q);
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'urdu': urdu, 'barcode': barcode, 'unit': unit, 'buy': buy, 'sell': sell, 'qty': qty, 'lowAt': lowAt};
  factory Product.fromJson(Map j) => Product(
    id: j['id'],
    name: j['name'],
    urdu: j['urdu'] ?? '',
    barcode: j['barcode'],
    unit: j['unit'],
    buy: j['buy'],
    sell: j['sell'],
    qty: (j['qty'] as num).toDouble(),
    lowAt: (j['lowAt'] as num).toDouble(),
  );
}

class Customer {
  String id, name, phone;
  Customer({String? id, required this.name, this.phone = ''}) : id = id ?? newId();
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'phone': phone};
  factory Customer.fromJson(Map j) => Customer(id: j['id'], name: j['name'], phone: j['phone']);
}

class Line {
  final String productId, name;
  double qty;
  final int price, cost;
  Line({required this.productId, required this.name, required this.qty, required this.price, required this.cost});
  int get total => (price * qty).round();
  int get costTotal => (cost * qty).round();
  Map<String, dynamic> toJson() => {'productId': productId, 'name': name, 'qty': qty, 'price': price, 'cost': cost};
  factory Line.fromJson(Map j) => Line(productId: j['productId'], name: j['name'], qty: (j['qty'] as num).toDouble(), price: j['price'], cost: j['cost']);
}

class Invoice {
  final String id;
  final int no, discount, paid;
  final DateTime date;
  final String? customerId;
  final String customerName;
  final String method; // Cash, Card or Khata
  final List<Line> lines;
  final double taxRate;
  bool returned;
  Invoice({
    String? id,
    required this.no,
    required this.date,
    this.customerId,
    this.customerName = 'Walk-in customer',
    this.method = 'Cash',
    required this.lines,
    this.discount = 0,
    this.taxRate = 0,
    required this.paid,
    this.returned = false,
  }) : id = id ?? newId();

  int get subtotal => lines.fold(0, (s, l) => s + l.total);
  int get tax => ((subtotal - discount) * taxRate / 100).round();
  int get total => subtotal - discount + tax;
  int get due => total - paid;
  int get profit => subtotal - discount - lines.fold(0, (s, l) => s + l.costTotal);

  Map<String, dynamic> toJson() => {
    'id': id,
    'no': no,
    'date': date.toIso8601String(),
    'customerId': customerId,
    'customerName': customerName,
    'method': method,
    'lines': lines.map((l) => l.toJson()).toList(),
    'discount': discount,
    'taxRate': taxRate,
    'paid': paid,
    'returned': returned,
  };
  factory Invoice.fromJson(Map j) => Invoice(
    id: j['id'],
    no: j['no'],
    date: DateTime.parse(j['date']),
    customerId: j['customerId'],
    customerName: j['customerName'],
    method: j['method'] ?? 'Cash',
    lines: [for (final l in j['lines']) Line.fromJson(l)],
    discount: j['discount'],
    taxRate: (j['taxRate'] as num).toDouble(),
    paid: j['paid'],
    returned: j['returned'],
  );
}

/// amount > 0: customer took credit ("you gave"); amount < 0: customer paid ("you got").
class KhataEntry {
  final String id, customerId, note;
  final int amount;
  final DateTime date;
  KhataEntry({String? id, required this.customerId, required this.amount, this.note = '', DateTime? date}) : id = id ?? newId(), date = date ?? DateTime.now();
  Map<String, dynamic> toJson() => {'id': id, 'customerId': customerId, 'amount': amount, 'note': note, 'date': date.toIso8601String()};
  factory KhataEntry.fromJson(Map j) => KhataEntry(id: j['id'], customerId: j['customerId'], amount: j['amount'], note: j['note'], date: DateTime.parse(j['date']));
}

// ponytail: all data is one JSON string in shared_preferences. Fine for a small shop;
// move to sqflite if it grows to thousands of bills.
class Store extends ChangeNotifier {
  static const demoEmail = 'demo@gmail.com', demoPass = 'demo';
  SharedPreferences? _prefs;
  String _key = 'data'; // 'demo' while the demo store is open, so it never touches the real shop
  bool get isDemo => _key == 'demo';

  Shop? shop;
  bool loggedIn = false;
  int nextNo = 1;
  List<Product> products = [];
  List<Customer> customers = [];
  List<Invoice> invoices = [];
  List<KhataEntry> entries = [];

  /// Until load() is called the store is in-memory only (used by tests).
  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    _key = _prefs!.getString('active') ?? 'data';
    _read();
  }

  void _read() => _fromJson(jsonDecode(_prefs?.getString(_key) ?? '{}'));

  void _use(String key) {
    _key = key;
    _prefs?.setString('active', key);
    _read();
  }

  Map<String, dynamic> toJson() => {
    'shop': shop?.toJson(),
    'loggedIn': loggedIn,
    'nextNo': nextNo,
    'products': products.map((e) => e.toJson()).toList(),
    'customers': customers.map((e) => e.toJson()).toList(),
    'invoices': invoices.map((e) => e.toJson()).toList(),
    'entries': entries.map((e) => e.toJson()).toList(),
  };

  void _fromJson(Map j) {
    shop = j['shop'] == null ? null : Shop.fromJson(j['shop']);
    loggedIn = j['loggedIn'] ?? false;
    nextNo = j['nextNo'] ?? 1;
    products = [for (final e in j['products'] ?? []) Product.fromJson(e)];
    customers = [for (final e in j['customers'] ?? []) Customer.fromJson(e)];
    invoices = [for (final e in j['invoices'] ?? []) Invoice.fromJson(e)];
    entries = [for (final e in j['entries'] ?? []) KhataEntry.fromJson(e)];
  }

  /// Updates the UI and saves everything on the phone.
  void save() {
    notifyListeners();
    _prefs?.setString(_key, jsonEncode(toJson()));
  }

  // ---------- account ----------
  void register(Shop s) {
    shop = s;
    loggedIn = true;
    save();
  }

  bool login(String email, String pass) {
    if (email.trim().toLowerCase() == demoEmail && pass == demoPass) {
      _use('demo');
      if (shop == null) seedDemo(this);
      loggedIn = true;
      save();
      return true;
    }
    final s = shop;
    if (s == null || s.email.toLowerCase() != email.trim().toLowerCase() || s.passHash != hashPass(pass)) return false;
    loggedIn = true;
    save();
    return true;
  }

  void logout() {
    loggedIn = false;
    save();
    if (isDemo) _use('data');
  }

  // ---------- products ----------
  Product? byBarcode(String code) => products.where((p) => p.barcode.isNotEmpty && p.barcode == code.trim()).firstOrNull;
  Product? productById(String id) => products.where((p) => p.id == id).firstOrNull;
  List<Product> get lowStock => products.where((p) => p.isLow).toList();

  void saveProduct(Product p) {
    if (!products.contains(p)) products.add(p);
    products.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    save();
  }

  void deleteProduct(Product p) {
    products.remove(p);
    save();
  }

  void restock(Product p, double qty, {int? buy}) {
    p.qty += qty;
    if (buy != null) p.buy = buy;
    save();
  }

  // ---------- customers & khata ----------
  Customer? customerById(String? id) => customers.where((c) => c.id == id).firstOrNull;
  int balance(String customerId) => entries.where((e) => e.customerId == customerId).fold(0, (s, e) => s + e.amount);
  int get totalReceivable => customers.fold(0, (s, c) => s + balance(c.id).clamp(0, 1 << 62));
  List<KhataEntry> entriesOf(String customerId) => entries.where((e) => e.customerId == customerId).toList()..sort((a, b) => b.date.compareTo(a.date));

  void saveCustomer(Customer c) {
    if (!customers.contains(c)) customers.add(c);
    customers.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    save();
  }

  void deleteCustomer(Customer c) {
    customers.remove(c);
    entries.removeWhere((e) => e.customerId == c.id);
    save();
  }

  void addEntry(String customerId, int amount, String note) {
    entries.add(KhataEntry(customerId: customerId, amount: amount, note: note));
    save();
  }

  // ---------- billing ----------
  /// Creates the invoice, reduces stock and puts any unpaid balance in the customer's khata.
  Invoice checkout({required List<Line> lines, int discount = 0, required int paid, Customer? customer, String method = 'Cash'}) {
    final inv = Invoice(
      no: nextNo,
      date: DateTime.now(),
      customerId: customer?.id,
      customerName: customer?.name ?? 'Walk-in customer',
      method: method,
      lines: lines,
      discount: discount,
      taxRate: shop?.taxRate ?? 0,
      paid: paid,
    );
    if (inv.due > 0 && customer == null) throw ArgumentError('Unpaid bills need a customer');
    nextNo++;
    for (final l in lines) {
      productById(l.productId)?.qty -= l.qty;
    }
    if (inv.due > 0) entries.add(KhataEntry(customerId: customer!.id, amount: inv.due, note: 'Bill #${inv.no}', date: inv.date));
    invoices.insert(0, inv);
    save();
    return inv;
  }

  /// Customer returned everything on the bill: stock comes back, unpaid balance is cancelled.
  void returnInvoice(Invoice inv) {
    if (inv.returned) return;
    inv.returned = true;
    for (final l in inv.lines) {
      productById(l.productId)?.qty += l.qty;
    }
    if (inv.due > 0 && inv.customerId != null) entries.add(KhataEntry(customerId: inv.customerId!, amount: -inv.due, note: 'Bill #${inv.no} returned'));
    save();
  }

  List<Invoice> salesBetween(DateTime from, DateTime to) => invoices.where((i) => !i.returned && !i.date.isBefore(from) && i.date.isBefore(to)).toList();
}

final store = Store();
