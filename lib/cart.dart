import 'package:flutter/material.dart';

class CartItem {
  CartItem({required this.productId, required this.name, required this.price, this.quantity = 1});
  final String productId;
  final String name;
  final num price;
  int quantity;
  num get total => price * quantity;
}

class CartStore extends ChangeNotifier {
  CartStore._();
  static final CartStore instance = CartStore._();
  final Map<String, CartItem> _items = {};
  List<CartItem> get items => List.unmodifiable(_items.values);
  int get itemCount => _items.values.fold(0, (sum, item) => sum + item.quantity);
  num get total => _items.values.fold<num>(0, (sum, item) => sum + item.total);

  void add({required String productId, required String name, required num price}) {
    final existing = _items[productId];
    if (existing == null) {
      _items[productId] = CartItem(productId: productId, name: name, price: price);
    } else {
      existing.quantity++;
    }
    notifyListeners();
  }

  void increase(String id) {
    final item = _items[id];
    if (item == null) return;
    item.quantity++;
    notifyListeners();
  }

  void decrease(String id) {
    final item = _items[id];
    if (item == null) return;
    if (item.quantity <= 1) {
      _items.remove(id);
    } else {
      item.quantity--;
    }
    notifyListeners();
  }

  void remove(String id) { _items.remove(id); notifyListeners(); }
  void clear() { _items.clear(); notifyListeners(); }
}

class CartPage extends StatelessWidget {
  const CartPage({super.key});
  static const _royal = Color(0xFF4527C9);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('سلة المشتريات')),
    body: AnimatedBuilder(
      animation: CartStore.instance,
      builder: (context, _) {
        final cart = CartStore.instance;
        if (cart.items.isEmpty) {
          return const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.shopping_cart_outlined, size: 68, color: Colors.grey),
            SizedBox(height: 12),
            Text('سلتك فارغة', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
            SizedBox(height: 6),
            Text('أضف المنتجات التي تريدها من المتاجر'),
          ]));
        }
        return Column(children: [
          Expanded(child: ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: cart.items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final item = cart.items[index];
              return Card(child: Padding(padding: const EdgeInsets.all(12), child: Row(children: [
                const CircleAvatar(backgroundColor: Color(0xFFF0EDFF), child: Icon(Icons.shopping_bag_outlined, color: _royal)),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(item.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('${item.price} ₪ للقطعة'),
                  Text('المجموع: ${item.total} ₪', style: const TextStyle(color: _royal, fontWeight: FontWeight.bold)),
                ])),
                IconButton(tooltip: 'تقليل الكمية', onPressed: () => cart.decrease(item.productId), icon: const Icon(Icons.remove_circle_outline)),
                Text('${item.quantity}', style: const TextStyle(fontWeight: FontWeight.bold)),
                IconButton(tooltip: 'زيادة الكمية', onPressed: () => cart.increase(item.productId), icon: const Icon(Icons.add_circle_outline, color: _royal)),
                IconButton(tooltip: 'حذف المنتج', onPressed: () => cart.remove(item.productId), icon: const Icon(Icons.delete_outline, color: Colors.red)),
              ])));
            },
          )),
          SafeArea(top: false, child: Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(color: Colors.white, boxShadow: [
              BoxShadow(color: Color(0x14000000), blurRadius: 10, offset: Offset(0, -3))
            ]),
            child: Row(children: [
              const Expanded(child: Text('الإجمالي', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold))),
              Text('${cart.total} ₪', style: const TextStyle(fontSize: 21, color: _royal, fontWeight: FontWeight.bold)),
            ]),
          )),
        ]);
      },
    ),
  );
}
