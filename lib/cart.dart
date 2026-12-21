import 'package:flutter/material.dart';
import 'main.dart';

/// السلة لمتجر واحد، محفوظة بالذاكرة طالما التطبيق مفتوح
class Cart {
  static String? storeId;
  static String? ref;
  static final items = <String, Map<String, dynamic>>{};

  static void add(Map<String, dynamic> p) {
    if (storeId != p['store_id']) items.clear();
    storeId = p['store_id'];
    ref = null;
    final line = items.putIfAbsent(p['id'], () => {...p, 'qty': 0});
    if (line['qty'] < 99) line['qty']++;
  }

  static void remove(String id) {
    ref = null;
    if (--items[id]!['qty'] < 1) items.remove(id);
  }

  static num get total => items.values
      .fold<num>(0, (s, p) => s + (p['price'] as num) * (p['qty'] as int));
}

class CartPage extends StatefulWidget {
  const CartPage({super.key});
  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  final phone = TextEditingController();
  final address = TextEditingController();
  final notes = TextEditingController();
  bool busy = false;

  void say(String t) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  Future<void> send() async {
    if (phone.text.trim().length < 7 || address.text.trim().length < 3) {
      say('اكتب رقم الهاتف والعنوان');
      return;
    }
    setState(() => busy = true);
    // نفس المرجع عند إعادة المحاولة حتى لا يتكرر الطلب
    Cart.ref ??= '${DateTime.now().microsecondsSinceEpoch}';
    try {
      await db.rpc('place_order', params: {
        'p_store': Cart.storeId,
        'p_ref': Cart.ref,
        'p_phone': phone.text,
        'p_address': address.text,
        'p_notes': notes.text,
        'p_items': [
          for (final p in Cart.items.values)
            {'product_id': p['id'], 'quantity': p['qty']}
        ],
      });
      Cart.items.clear();
      Cart.ref = null;
      if (mounted) say('تم إرسال الطلب');
    } catch (_) {
      if (mounted) say('لم يتم إرسال الطلب، حاول مرة أخرى');
    }
    if (mounted) setState(() => busy = false);
  }

  Widget field(TextEditingController c, String label) => TextField(
      controller: c, decoration: InputDecoration(labelText: label));

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('السلة')),
        body: Cart.items.isEmpty
            ? const Center(child: Text('السلة فارغة'))
            : ListView(padding: const EdgeInsets.all(16), children: [
                for (final p in Cart.items.values)
                  ListTile(
                    title: Text(p['name']),
                    subtitle: Text('${p['qty']} × ${p['price']} ₪'),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(
                          icon: const Icon(Icons.remove),
                          onPressed: busy
                              ? null
                              : () => setState(() => Cart.remove(p['id']))),
                      IconButton(
                          icon: const Icon(Icons.add),
                          onPressed: busy
                              ? null
                              : () => setState(() => Cart.add(p))),
                    ]),
                  ),
                Text('مجموع المنتجات: ${Cart.total} ₪ (بدون التوصيل)',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                field(phone, 'رقم الهاتف'),
                field(address, 'المنطقة والحي وأقرب معلم'),
                field(notes, 'ملاحظات'),
                const SizedBox(height: 16),
                FilledButton(
                    onPressed: busy ? null : send,
                    child: const Text('تأكيد الطلب')),
              ]),
      );
}

class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});
  static const labels = {
    'pending': 'بانتظار القبول',
    'accepted': 'مقبول',
    'preparing': 'قيد التجهيز',
    'delivering': 'في الطريق',
    'delivered': 'تم التسليم',
    'cancelled': 'ملغي',
  };
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('الطلبات')),
        body: FutureBuilder<List<Map<String, dynamic>>>(
          future: db
              .from('orders')
              .select('*, order_items(*)')
              .order('created_at', ascending: false),
          builder: (context, snap) {
            if (snap.hasError) {
              return const Center(child: Text('تعذر التحميل'));
            }
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.data!.isEmpty) {
              return const Center(child: Text('لا توجد طلبات'));
            }
            return ListView(children: [
              for (final o in snap.data!)
                Card(
                  child: ExpansionTile(
                    title: Text('${o['total']} ₪ - ${labels[o['status']]}'),
                    subtitle: Text('${o['address']} - ${o['phone']}'),
                    children: [
                      for (final i in o['order_items'])
                        ListTile(
                            title: Text(i['name']),
                            trailing: Text('× ${i['quantity']}')),
                    ],
                  ),
                ),
            ]);
          },
        ),
      );
}
