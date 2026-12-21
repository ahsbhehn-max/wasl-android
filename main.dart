import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'catalog.dart';

const navy = Color(0xFF17195C);
const royal = Color(0xFF4527C9);
const gold = Color(0xFFF5B82E);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://ltblsrxxemwjrvfnaxre.supabase.co',
    anonKey: 'sb_publishable_4drGSHppgmVKNfKbVs6H_w_tltUznJg',
  );
  runApp(const WaslApp());
}

SupabaseClient get db => Supabase.instance.client;

class WaslApp extends StatelessWidget {
  const WaslApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'وصل',
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: royal, primary: royal),
          scaffoldBackgroundColor: const Color(0xFFF4F4F8),
          appBarTheme: const AppBarTheme(
              backgroundColor: navy, foregroundColor: Colors.white),
        ),
        home: StreamBuilder<AuthState>(
          stream: db.auth.onAuthStateChange,
          builder: (_, __) => db.auth.currentSession == null
              ? const LoginPage()
              : const CatalogPage(),
        ),
      );
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool busy = false;

  void say(String text) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(text)));

  Future<void> submit(bool signUp) async {
    setState(() => busy = true);
    try {
      if (signUp) {
        await db.auth
            .signUp(email: email.text.trim(), password: password.text);
        if (mounted) say('افتح بريدك وأكد الحساب، ثم سجّل الدخول');
      } else {
        await db.auth.signInWithPassword(
            email: email.text.trim(), password: password.text);
      }
    } on AuthException catch (e) {
      if (mounted) say(e.message);
    } catch (_) {
      if (mounted) say('تعذر الاتصال. تحقق من الإنترنت وحاول مرة أخرى');
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: navy,
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(children: [
              const Text('وَصْل',
                  style: TextStyle(
                      color: gold, fontSize: 56, fontWeight: FontWeight.bold)),
              const Text('كل احتياجاتك.. نوصلك لها.',
                  style: TextStyle(color: Colors.white)),
              const SizedBox(height: 32),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(children: [
                    TextField(
                        controller: email,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                            labelText: 'البريد الإلكتروني')),
                    TextField(
                        controller: password,
                        obscureText: true,
                        decoration: const InputDecoration(
                            labelText: 'كلمة المرور')),
                    const SizedBox(height: 20),
                    FilledButton(
                        onPressed: busy ? null : () => submit(false),
                        child: const Text('تسجيل الدخول')),
                    TextButton(
                        onPressed: busy ? null : () => submit(true),
                        child: const Text('إنشاء حساب جديد')),
                  ]),
                ),
              ),
            ]),
          ),
        ),
      );
}

class PaymentPage extends StatefulWidget {
  const PaymentPage({super.key});
  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  late Future<List<Map<String, dynamic>>> methods = load();

  Future<List<Map<String, dynamic>>> load() => db
      .from('payment_methods')
      .select()
      .eq('is_active', true)
      .order('sort_order', ascending: true);

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('وسائل الدفع')),
        body: FutureBuilder(
          future: methods,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return Center(
                child: FilledButton(
                    onPressed: () => setState(() {
                          methods = load();
                        }),
                    child: const Text('تعذر التحميل، أعد المحاولة')),
              );
            }
            return ListView(padding: const EdgeInsets.all(12), children: [
              for (final m in snap.data!)
                Card(
                  child: ListTile(
                    title: Text(m['name_ar'],
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(
                        '${m['account_holder']}\n${m['account_number']}'),
                    isThreeLine: true,
                    trailing: IconButton(
                      tooltip: 'نسخ الرقم',
                      icon: const Icon(Icons.copy, color: royal),
                      onPressed: () async {
                        await Clipboard.setData(
                            ClipboardData(text: m['account_number']));
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('تم نسخ الرقم')));
                        }
                      },
                    ),
                  ),
                ),
            ]);
          },
        ),
      );
}
