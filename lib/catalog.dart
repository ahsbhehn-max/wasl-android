import 'package:flutter/material.dart';
import 'main.dart';
import 'cart.dart';

typedef Row_ = Map<String, dynamic>;

/// شاشة واحدة لثلاثة مستويات: الأقسام ثم المتاجر ثم المنتجات
class CatalogPage extends StatefulWidget {
  const CatalogPage(
      {super.key, this.level = 0, this.parentId, this.title = 'وصل'});
  final int level;
  final String? parentId;
  final String title;
  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  static const tables = ['store_categories', 'stores', 'products'];
  static const parents = ['', 'category_id', 'store_id'];
  late Future<List<Row_>> items = load();
  bool isAdmin = false;

  @override
  void initState() {
    super.initState();
    checkAdmin();
  }

  Future<void> checkAdmin() async {
    try {
      final r = await db.from('user_roles').select().eq('role', 'admin');
      if (mounted) setState(() => isAdmin = r.isNotEmpty);
    } catch (_) {}
  }

  Future<List<Row_>> load() async {
    var q = db.from(tables[widget.level]).select().eq('is_active', true);
    if (widget.level > 0) q = q.eq(parents[widget.level], widget.parentId!);
    return q.order(widget.level == 0 ? 'sort_order' : 'created_at',
        ascending: true);
  }

  void reload() => setState(() {
        items = load();
      });

  Future<void> add() async {
    final name = TextEditingController();
    final extra = TextEditingController();
    final isStore = widget.level == 1;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(isStore ? 'إضافة متجر' : 'إضافة منتج'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'الاسم')),
          TextField(
              controller: extra,
              keyboardType:
                  isStore ? TextInputType.text : TextInputType.number,
              decoration: InputDecoration(
                  labelText: isStore ? 'المنطقة' : 'السعر ₪')),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('حفظ')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await db.from(tables[widget.level]).insert({
        'name': name.text.trim(),
        parents[widget.level]: widget.parentId,
        if (isStore) 'area': extra.text.trim(),
        if (!isStore) 'price': num.parse(extra.text.trim()),
      });
      reload();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('لم يتم الحفظ. تحقق من البيانات والإنترنت')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.title), actions: [
          if (widget.level == 2)
            AnimatedBuilder(
              animation: CartStore.instance,
              builder: (context, _) => Stack(
                alignment: Alignment.center,
                children: [
                  IconButton(
                    tooltip: 'سلة المشتريات',
                    icon: const Icon(Icons.shopping_cart_outlined),
                    onPressed: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const CartPage())),
                  ),
                  if (CartStore.instance.itemCount > 0)
                    Positioned(top: 5, right: 5, child: CircleAvatar(
                      radius: 9, backgroundColor: gold,
                      child: Text('${CartStore.instance.itemCount}',
                        style: const TextStyle(color: Colors.black, fontSize: 10)),
                    )),
                ],
              ),
            ),
          if (widget.level == 0) ...[
            IconButton(
                tooltip: 'وسائل الدفع',
                icon: const Icon(Icons.account_balance_wallet),
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const PaymentPage()))),
            IconButton(
                tooltip: 'تسجيل الخروج',
                icon: const Icon(Icons.logout),
                onPressed: () => db.auth.signOut()),
          ]
        ]),
        floatingActionButton: isAdmin && widget.level > 0
            ? FloatingActionButton(
                onPressed: add, child: const Icon(Icons.add))
            : null,
        body: FutureBuilder<List<Row_>>(
          future: items,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return Center(
                  child: FilledButton(
                      onPressed: reload,
                      child: const Text('تعذر التحميل، أعد المحاولة')));
            }
            if (snap.data!.isEmpty) {
              return Center(
                  child: Text(widget.level == 1
                      ? 'لا توجد متاجر في هذا القسم بعد'
                      : 'لا توجد منتجات بعد'));
            }
            return ListView(padding: const EdgeInsets.all(12), children: [
              for (final m in snap.data!)
                Card(
                  child: ListTile(
                    title: Text(m['name'],
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: widget.level == 1 ? Text(m['area']) : null,
                    trailing: widget.level == 2
                        ? Row(mainAxisSize: MainAxisSize.min, children: [
                            Text('${m['price']} ₪',
                                style: const TextStyle(color: royal, fontSize: 16)),
                            IconButton(
                              tooltip: 'أضف إلى السلة',
                              icon: const Icon(Icons.add_shopping_cart, color: royal),
                              onPressed: () {
                                final rawPrice = m['price'];
                                final price = rawPrice is num ? rawPrice : num.tryParse('$rawPrice');
                                if (price == null) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('سعر المنتج غير صالح')));
                                  return;
                                }
                                CartStore.instance.add(
                                  productId: m['id'].toString(),
                                  name: m['name'].toString(),
                                  price: price,
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('تمت إضافة ${m['name']} إلى السلة')));
                              },
                            ),
                          ])
                        : const Icon(Icons.chevron_right),
                    onTap: widget.level == 2
                        ? null
                        : () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => CatalogPage(
                                    level: widget.level + 1,
                                    parentId: m['id'],
                                    title: m['name']))),
                  ),
                ),
            ]);
          },
        ),
      );
}
