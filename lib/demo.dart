import 'dart:math';

import 'store.dart';

// Loose items: name, Urdu name, unit, sell price.
const _loose = [
  ('Sugar', 'چینی', 'kg', 155),
  ('Flour (Atta)', 'آٹا', 'kg', 120),
  ('Basmati Rice', 'باسمتی چاول', 'kg', 380),
  ('Sella Rice', 'سیلا چاول', 'kg', 320),
  ('Daal Masoor', 'دال مسور', 'kg', 300),
  ('Daal Moong', 'دال مونگ', 'kg', 340),
  ('Daal Chana', 'دال چنا', 'kg', 280),
  ('Daal Mash', 'دال ماش', 'kg', 520),
  ('White Chana', 'سفید چنے', 'kg', 360),
  ('Black Chana', 'کالے چنے', 'kg', 290),
  ('Besan', 'بیسن', 'kg', 300),
  ('Maida', 'میدہ', 'kg', 140),
  ('Suji', 'سوجی', 'kg', 160),
  ('Potato', 'آلو', 'kg', 80),
  ('Onion', 'پیاز', 'kg', 120),
  ('Tomato', 'ٹماٹر', 'kg', 140),
  ('Garlic', 'لہسن', 'kg', 600),
  ('Ginger', 'ادرک', 'kg', 700),
  ('Green Chilli', 'ہری مرچ', 'kg', 200),
  ('Lemon', 'لیموں', 'kg', 300),
  ('Eggs', 'انڈے', 'dozen', 360),
  ('Milk', 'دودھ', 'ltr', 220),
  ('Yogurt', 'دہی', 'kg', 240),
  ('Bread', 'ڈبل روٹی', 'pcs', 150),
  ('Banana', 'کیلا', 'dozen', 180),
  ('Apple', 'سیب', 'kg', 280),
  ('Dates', 'کھجور', 'kg', 900),
  ('Peanuts', 'مونگ پھلی', 'kg', 650),
  ('Gur', 'گڑ', 'kg', 260),
  ('Salt (loose)', 'نمک', 'kg', 60),
];

// Packed items: name, Urdu name, size → sell price.
const _packed = [
  ('Tapal Danedar Tea', 'تپال چائے', {'95g': 250, '190g': 480, '475g': 1150, '950g': 2250}),
  ('Lipton Yellow Label Tea', 'لپٹن چائے', {'95g': 270, '190g': 520, '475g': 1250}),
  ('Vital Tea', 'وائٹل چائے', {'190g': 450, '475g': 1080}),
  ('Dalda Cooking Oil', 'ڈالڈا تیل', {'1L': 560, '3L': 1650, '5L': 2700}),
  ('Habib Cooking Oil', 'حبیب تیل', {'1L': 540, '5L': 2600}),
  ('Sufi Banaspati Ghee', 'صوفی گھی', {'1kg': 550, '5kg': 2700}),
  ('Dalda Banaspati Ghee', 'ڈالڈا گھی', {'1kg': 570, '5kg': 2800}),
  ('Olpers Milk', 'اولپرز دودھ', {'250ml': 90, '1L': 290}),
  ('Nestle Milkpak', 'ملک پیک', {'250ml': 95, '1L': 300}),
  ('Nido Milk Powder', 'نیڈو', {'390g': 1350, '900g': 2950}),
  ('Tarang Tea Whitener', 'ترنگ', {'250ml': 80, '1L': 260}),
  ('National Salt', 'نیشنل نمک', {'800g': 70}),
  ('Shan Biryani Masala', 'شان بریانی مصالحہ', {'50g': 140, '100g': 260}),
  ('Shan Karahi Masala', 'شان کڑاہی مصالحہ', {'50g': 140}),
  ('National Red Chilli Powder', 'لال مرچ', {'100g': 180, '200g': 340}),
  ('National Haldi Powder', 'ہلدی', {'100g': 150, '200g': 280}),
  ('National Garam Masala', 'گرم مصالحہ', {'50g': 180}),
  ('Knorr Noodles', 'نوڈلز', {'66g': 70, '4 pack': 270}),
  ('Shan Custard', 'کسٹرڈ', {'300g': 320}),
  ('Rafhan Jelly', 'جیلی', {'80g': 120}),
  ('National Ketchup', 'کیچپ', {'500g': 380, '1kg': 650}),
  ('Mitchells Jam', 'جیم', {'450g': 520}),
  ('Peek Freans Sooper', 'سوپر بسکٹ', {'Half roll': 50, 'Family': 120}),
  ('Peek Freans Rio', 'ریو بسکٹ', {'Half roll': 50, 'Family': 120}),
  ('LU Prince', 'پرنس بسکٹ', {'Half roll': 50, 'Family': 130}),
  ('LU Tuc', 'ٹک بسکٹ', {'Half roll': 50, 'Family': 120}),
  ('Candi Biscuit', 'کینڈی بسکٹ', {'Half roll': 40}),
  ('Lays Chips', 'لیز', {'Small': 50, 'Large': 100}),
  ('Kurkure', 'کرکرے', {'Small': 50, 'Large': 100}),
  ('Slanty', 'سلانٹی', {'Small': 30}),
  ('Dairy Milk Chocolate', 'چاکلیٹ', {'Small': 120, 'Large': 450}),
  ('Coca-Cola', 'کوکا کولا', {'345ml': 100, '1.5L': 220, '2.25L': 290}),
  ('Pepsi', 'پیپسی', {'345ml': 100, '1.5L': 220, '2.25L': 290}),
  ('Sprite', 'سپرائٹ', {'345ml': 100, '1.5L': 220}),
  ('Nestle Water', 'پانی', {'500ml': 60, '1.5L': 100, '19L': 300}),
  ('Rooh Afza', 'روح افزا', {'800ml': 450}),
  ('Tang Orange', 'ٹینگ', {'375g': 650, '750g': 1200}),
  ('Nescafe Classic', 'کافی', {'50g': 750}),
  ('Lifebuoy Soap', 'لائف بوائے صابن', {'Small': 90, 'Large': 140}),
  ('Lux Soap', 'لکس صابن', {'Small': 100, 'Large': 150}),
  ('Safeguard Soap', 'سیف گارڈ صابن', {'Small': 120, 'Large': 170}),
  ('Surf Excel', 'سرف', {'500g': 380, '1kg': 720, '2kg': 1400}),
  ('Ariel', 'ایریل', {'500g': 420, '1kg': 790}),
  ('Bonus Tristar', 'بونس سرف', {'1kg': 450}),
  ('Lemon Max Bar', 'لیمن میکس', {'Small': 70, 'Large': 140}),
  ('Harpic', 'ہارپک', {'500ml': 420}),
  ('Head & Shoulders Shampoo', 'شیمپو', {'185ml': 650, '360ml': 1150}),
  ('Sunsilk Shampoo', 'سن سلک شیمپو', {'185ml': 520, '360ml': 950}),
  ('Colgate Toothpaste', 'ٹوتھ پیسٹ', {'75g': 230, '150g': 420}),
  ('Dettol', 'ڈیٹول', {'250ml': 450}),
  ('Vaseline Lotion', 'لوشن', {'200ml': 600}),
  ('Gillette Blade', 'بلیڈ', {'5 pack': 300}),
  ('Matchbox', 'ماچس', {'10 pack': 60}),
  ('Candle', 'موم بتی', {'Pack': 120}),
  ('Panadol', 'پیناڈول', {'Strip': 40}),
  ('Rose Petal Tissue', 'ٹشو', {'Box': 220}),
  ('Pampers Diapers', 'پیمپرز', {'Small': 1800, 'Medium': 2100, 'Large': 2400}),
];

const _customers = [
  ('Ahmed Raza', '0300 1234567'),
  ('Bilal Khan', '0301 2345678'),
  ('Fatima Bibi', '0302 3456789'),
  ('Usman Ali', '0303 4567890'),
  ('Ayesha Siddiqui', '0304 5678901'),
  ('Hamza Sheikh', '0305 6789012'),
  ('Zainab Noor', '0306 7890123'),
  ('Imran Butt', '0307 8901234'),
  ('Sana Malik', '0308 9012345'),
  ('Tariq Mehmood', '0309 0123456'),
  ('Nadia Hussain', '0311 1122334'),
  ('Kamran Akmal', '0312 2233445'),
  ('Rabia Anwar', '0313 3344556'),
  ('Shahid Iqbal', '0314 4455667'),
  ('Hina Qureshi', '0315 5566778'),
  ('Faisal Javed', '0316 6677889'),
  ('Asma Rehman', '0317 7788990'),
  ('Waqas Ahmed', '0318 8899001'),
  ('Mariam Saleem', '0319 9900112'),
  ('Junaid Chaudhry', '0320 1011121'),
];

/// Fills [s] with a demo kiryana shop: ~150 products, 20 customers and a month of bills.
void seedDemo(Store s) {
  final r = Random(7);
  s.shop = Shop(name: 'Demo Kiryana Store', owner: 'Demo Owner', email: Store.demoEmail, phone: '0300 0000000', address: 'Main Bazaar, Lahore', passHash: hashPass(Store.demoPass));

  var n = 0;
  Product make(String name, String urdu, String unit, int sell) {
    n++;
    // a few items start low or out of stock so alerts show
    final qty = n % 17 == 0 ? 0.0 : (n % 9 == 0 ? 3.0 : 10.0 + r.nextInt(90));
    return Product(id: 'demo-p$n', name: name, urdu: urdu, barcode: '${8960000 + n}', unit: unit, buy: (sell * .85).round(), sell: sell, qty: qty);
  }

  s.products = [
    for (final (name, urdu, unit, sell) in _loose) make(name, urdu, unit, sell),
    for (final (name, urdu, sizes) in _packed)
      for (final MapEntry(key: size, value: sell) in sizes.entries) make('$name $size', urdu, 'pcs', sell),
  ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  s.customers = [for (final (i, (name, phone)) in _customers.indexed) Customer(id: 'demo-c$i', name: name, phone: phone)];

  // ~2-3 bills a day for the last 30 days
  final now = DateTime.now();
  final invoices = <Invoice>[];
  for (var no = 1; no <= 80; no++) {
    final date = now.subtract(Duration(days: 30 - (no * 30 ~/ 80), hours: r.nextInt(10), minutes: r.nextInt(60)));
    final lines = <Line>[];
    for (var k = 0; k < 1 + r.nextInt(5); k++) {
      final p = s.products[r.nextInt(s.products.length)];
      if (lines.any((l) => l.productId == p.id)) continue;
      lines.add(Line(productId: p.id, name: p.name, qty: 1.0 + r.nextInt(3), price: p.sell, cost: p.buy));
    }
    final roll = r.nextInt(10);
    final method = roll < 6 ? 'Cash' : (roll < 8 ? 'Card' : 'Khata');
    final c = method == 'Khata' || r.nextBool() ? s.customers[r.nextInt(s.customers.length)] : null;
    final total = lines.fold(0, (t, l) => t + l.total);
    final paid = method == 'Khata' ? total * r.nextInt(3) ~/ 4 : total;
    invoices.add(Invoice(id: 'demo-i$no', no: no, date: date, customerId: c?.id, customerName: c?.name ?? 'Walk-in customer', method: method, lines: lines, paid: paid));
  }
  s.invoices = invoices.reversed.toList();
  s.nextNo = 81;

  s.entries = [
    for (final i in invoices)
      if (i.due > 0) KhataEntry(id: 'demo-e${i.no}', customerId: i.customerId!, amount: i.due, note: 'Bill #${i.no}', date: i.date),
  ];
  // some customers paid part back
  for (final c in s.customers.take(8)) {
    final bal = s.balance(c.id);
    if (bal <= 0) continue;
    s.entries.add(
      KhataEntry(
        id: 'demo-pay-${c.id}',
        customerId: c.id,
        amount: -(bal ~/ 2),
        note: 'I got',
        date: now.subtract(Duration(days: r.nextInt(5))),
      ),
    );
  }
}
