import 'package:flutter_test/flutter_test.dart';
import 'package:hisabipro/screens/customers.dart';
import 'package:hisabipro/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('login is remembered after app restart until logout', () async {
    SharedPreferences.setMockInitialValues({});
    final first = Store();
    await first.load();
    first.register(Shop(name: 'My Shop', owner: 'A', email: 'a@b.co', passHash: hashPass('secret')));
    await Future.delayed(Duration.zero);

    final reopened = Store(); // simulates closing and reopening the app
    await reopened.load();
    expect(reopened.loggedIn, isTrue);
    expect(reopened.shop!.name, 'My Shop');

    reopened.logout();
    await Future.delayed(Duration.zero);
    final afterLogout = Store();
    await afterLogout.load();
    expect(afterLogout.loggedIn, isFalse);
    expect(afterLogout.shop, isNotNull); // account stays, only the session ends
  });

  test('sale reduces stock, credit goes to khata, return reverses both', () {
    final s = Store(); // in-memory: load() not called
    s.shop = Shop(name: 'Test', owner: 'A', email: 'a@b.co', passHash: hashPass('secret'), taxRate: 10);
    final sugar = Product(name: 'Sugar', buy: 130, sell: 150, qty: 10);
    final c = Customer(name: 'Ali');
    s.saveProduct(sugar);
    s.saveCustomer(c);

    final inv = s.checkout(
      lines: [Line(productId: sugar.id, name: 'Sugar', qty: 2, price: 150, cost: 130)],
      discount: 50,
      paid: 100,
      customer: c,
    );
    expect(inv.subtotal, 300);
    expect(inv.tax, 25); // 10% of 250
    expect(inv.total, 275);
    expect(inv.profit, 300 - 50 - 260);
    expect(sugar.qty, 8);
    expect(s.balance(c.id), 175);

    s.returnInvoice(inv);
    expect(sugar.qty, 10);
    expect(s.balance(c.id), 0);
    expect(s.salesBetween(DateTime(2000), DateTime(3000)), isEmpty);

    expect(
      () => s.checkout(
        lines: [Line(productId: sugar.id, name: 'Sugar', qty: 1, price: 150, cost: 130)],
        paid: 0,
      ),
      throwsArgumentError,
    );

    expect(s.login('A@B.co ', 'secret'), isTrue);
    expect(s.login('a@b.co', 'wrong'), isFalse);
  });

  test('demo login opens a separate seeded store, logout returns to the real shop', () async {
    SharedPreferences.setMockInitialValues({});
    final s = Store();
    await s.load();
    s.register(Shop(name: 'Real Shop', owner: 'A', email: 'a@b.co', passHash: hashPass('secret')));
    s.logout();

    expect(s.login('Demo@gmail.com', 'demo'), isTrue);
    expect(s.isDemo, isTrue);
    expect(s.shop!.name, 'Demo Kiryana Store');
    expect(s.products.length, greaterThan(100));
    expect(s.invoices.map((i) => i.method).toSet(), {'Cash', 'Card', 'Khata'});
    expect(s.totalReceivable, greaterThan(0));
    expect(s.products.where((p) => p.matches('چینی')), isNotEmpty);

    s.logout();
    expect(s.isDemo, isFalse);
    expect(s.shop!.name, 'Real Shop');
    expect(s.products, isEmpty);

    expect(waNumber('0300 1234567'), '923001234567');
    expect(waNumber('+92 300-1234567'), '923001234567');
  });
}
