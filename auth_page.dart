import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
class AuthPage extends StatefulWidget {
  const AuthPage({super.key});
  @override State<AuthPage> createState() => _AuthPageState();
}
class _AuthPageState extends State<AuthPage> {
  final email = TextEditingController(), password = TextEditingController();
  bool busy = false; String? error;
  Future<void> submit(bool create) async {
    setState(() { busy = true; error = null; });
    try {
      if (create) {
        await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email.text.trim(), password: password.text);
      } else {
        await FirebaseAuth.instance.signInWithEmailAndPassword(email: email.text.trim(), password: password.text);
      }
      if (mounted) Navigator.pop(context, true);
    } on FirebaseAuthException catch (e) {
      setState(() => error = e.message ?? e.code);
    } catch (_) {
      setState(() => error = 'Firebase غير مهيأ. يلزم إعداد مشروع Firebase أولاً.');
    } finally { if (mounted) setState(() => busy = false); }
  }
  @override void dispose() { email.dispose(); password.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('الحساب / Account')),
    body: ListView(padding: const EdgeInsets.all(20), children: [
      const Text('اربط رصيدك ببريدك الإلكتروني حتى لا يعود بعد حذف التطبيق.', textDirection: TextDirection.rtl),
      const SizedBox(height: 16),
      TextField(controller: email, keyboardType: TextInputType.emailAddress,
        decoration: const InputDecoration(labelText: 'البريد الإلكتروني / Email')),
      const SizedBox(height: 12),
      TextField(controller: password, obscureText: true,
        decoration: const InputDecoration(labelText: 'كلمة المرور / Password')),
      if (error != null) Text(error!, style: const TextStyle(color: Colors.red)),
      const SizedBox(height: 18),
      FilledButton(onPressed: busy ? null : () => submit(false), child: const Text('تسجيل الدخول / Sign in')),
      OutlinedButton(onPressed: busy ? null : () => submit(true), child: const Text('إنشاء حساب / Create account')),
      TextButton(onPressed: () async {
        if (email.text.trim().isNotEmpty) {
          await FirebaseAuth.instance.sendPasswordResetEmail(email: email.text.trim());
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إرسال رابط إعادة التعيين إن كان البريد مسجلاً.')));
        }
      }, child: const Text('نسيت كلمة المرور؟')),
    ]),
  );
}
