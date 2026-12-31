import 'package:material_ui/material_ui.dart';

import '../store.dart';
import '../ui.dart';
import 'home.dart';

void _go(BuildContext context, Widget page) => Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => page), (_) => false);

// ---------------- Splash ----------------
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.wait([store.load(), Future.delayed(const Duration(milliseconds: 1200))]).then((_) {
      if (!mounted) return;
      _go(context, store.loggedIn ? const HomeShell() : (store.shop == null ? const RegisterScreen() : const LoginScreen()));
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [Color(0xFF166534), Color(0xFF052E16)], begin: Alignment.topCenter, end: Alignment.bottomCenter),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: .6, end: 1),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutBack,
            builder: (_, v, child) => Transform.scale(
              scale: v,
              child: Opacity(opacity: v.clamp(0, 1), child: child),
            ),
            child: const Logo(size: 96),
          ),
          const SizedBox(height: 24),
          const Text(
            'HisabiPRO',
            style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: .5),
          ),
          const SizedBox(height: 6),
          const Text('Inventory & Billing', style: TextStyle(color: Color(0xFFBBF7D0), fontSize: 15)),
          const SizedBox(height: 48),
          const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white70)),
        ],
      ),
    ),
  );
}

// ---------------- shared auth layout ----------------
class _AuthLayout extends StatelessWidget {
  final String title, subtitle;
  final List<Widget> children;
  const _AuthLayout({required this.title, required this.subtitle, required this.children});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: Logo(size: 72)),
                const SizedBox(height: 24),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 28),
                ...children,
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

String? _vRequired(String? v) => (v == null || v.trim().isEmpty) ? 'Required' : null;
String? _vEmail(String? v) => (v == null || !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())) ? 'Enter a valid email' : null;

// ---------------- Login ----------------
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController(text: store.shop?.email);
  final _pass = TextEditingController();
  bool _hide = true;

  void _submit() {
    if (!_form.currentState!.validate()) return;
    if (store.login(_email.text, _pass.text)) {
      _go(context, const HomeShell());
    } else {
      toast(context, 'Wrong email or password');
    }
  }

  @override
  Widget build(BuildContext context) => _AuthLayout(
    title: 'Welcome back',
    subtitle: 'Sign in to ${store.shop?.name ?? 'your shop'}',
    children: [
      Form(
        key: _form,
        child: Column(
          children: [
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline_rounded)),
              validator: _vEmail,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _pass,
              obscureText: _hide,
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: 'Password',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined), onPressed: () => setState(() => _hide = !_hide)),
              ),
              validator: _vRequired,
            ),
          ],
        ),
      ),
      const SizedBox(height: 24),
      FilledButton(onPressed: _submit, child: const Text('Sign in')),
      const SizedBox(height: 8),
      TextButton.icon(
        onPressed: () {
          _email.text = Store.demoEmail;
          _pass.text = Store.demoPass;
          _submit();
        },
        icon: const Icon(Icons.storefront_rounded),
        label: const Text('Try demo store (demo@gmail.com / demo)'),
      ),
      TextButton(
        onPressed: () async {
          if (store.shop == null ||
              await confirm(context, 'Create new shop?', 'This phone already has a shop account. Creating a new one replaces its login details (your stock and bills are kept).', ok: 'Continue') &&
                  context.mounted) {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterScreen()));
          }
        },
        child: const Text('New shop? Create account'),
      ),
    ],
  );
}

// ---------------- Registration ----------------
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _shop = TextEditingController(), _owner = TextEditingController(), _phone = TextEditingController(), _email = TextEditingController(), _pass = TextEditingController();
  bool _hide = true;

  void _submit() {
    if (!_form.currentState!.validate()) return;
    store.register(
      Shop(
        name: _shop.text.trim(),
        owner: _owner.text.trim(),
        phone: _phone.text.trim(),
        email: _email.text.trim(),
        passHash: hashPass(_pass.text),
        taxRate: store.shop?.taxRate ?? 0,
        address: store.shop?.address ?? '',
      ),
    );
    _go(context, const HomeShell());
  }

  @override
  Widget build(BuildContext context) => _AuthLayout(
    title: 'Create your shop',
    subtitle: 'Works fully offline. Your data stays on this phone.',
    children: [
      Form(
        key: _form,
        child: Column(
          children: [
            TextFormField(
              controller: _shop,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Shop name', prefixIcon: Icon(Icons.storefront_outlined)),
              validator: _vRequired,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _owner,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Owner name', prefixIcon: Icon(Icons.person_outline_rounded)),
              validator: _vRequired,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Phone (optional)', prefixIcon: Icon(Icons.phone_outlined)),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline_rounded)),
              validator: _vEmail,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _pass,
              obscureText: _hide,
              decoration: InputDecoration(
                labelText: 'Password',
                helperText: 'At least 6 characters',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined), onPressed: () => setState(() => _hide = !_hide)),
              ),
              validator: (v) => (v ?? '').length < 6 ? 'At least 6 characters' : null,
            ),
          ],
        ),
      ),
      const SizedBox(height: 24),
      FilledButton(onPressed: _submit, child: const Text('Create account')),
      const SizedBox(height: 12),
      TextButton(
        onPressed: () => Navigator.canPop(context) ? Navigator.pop(context) : Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
        child: const Text('Already have an account or want the demo? Sign in'),
      ),
    ],
  );
}
