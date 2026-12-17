import 'package:flutter/material.dart';

import '../../data/loyalty_repository.dart';
import '../../widgets/common.dart';
import 'auth_header.dart';

/// ลืมรหัสผ่าน 2 ขั้น: (1) ขอรหัส 6 หลักทางอีเมล (2) ใส่รหัส + ตั้งรหัสผ่านใหม่
class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _pass = TextEditingController();
  bool _codeSent = false;
  bool _loading = false;
  String? _info;

  @override
  void dispose() {
    for (final c in [_email, _code, _pass]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      if (!_codeSent) {
        final msg = await Repo.instance.forgotPassword(_email.text.trim());
        setState(() {
          _codeSent = true;
          _info = msg;
        });
      } else {
        await Repo.instance.resetPassword(email: _email.text.trim(), code: _code.text.trim(), pass: _pass.text);
        if (!mounted) return;
        showMessage(context, 'ตั้งรหัสผ่านใหม่แล้ว กรุณาเข้าสู่ระบบ');
        Navigator.maybePop(context);
      }
    } catch (e) {
      if (mounted) showMessage(context, '$e', error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AuthHeader(
                      title: 'ลืมรหัสผ่าน',
                      subtitle: _codeSent ? 'กรอกรหัส 6 หลักจากอีเมล แล้วตั้งรหัสผ่านใหม่' : 'เราจะส่งรหัส 6 หลักไปที่อีเมลของคุณ',
                    ),
                    TextFormField(
                      controller: _email,
                      enabled: !_codeSent,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'อีเมล', prefixIcon: Icon(Icons.email_outlined)),
                      validator: validateEmail,
                    ),
                    if (_codeSent) ...[
                      if (_info != null)
                        Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text(_info!)),
                      TextFormField(
                        controller: _code,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        decoration: const InputDecoration(labelText: 'รหัส 6 หลัก', prefixIcon: Icon(Icons.pin_outlined)),
                        validator: (v) => (v == null || v.trim().length != 6) ? 'กรอกรหัส 6 หลัก' : null,
                      ),
                      TextFormField(
                        controller: _pass,
                        obscureText: true,
                        decoration: const InputDecoration(labelText: 'รหัสผ่านใหม่', prefixIcon: Icon(Icons.lock_outline)),
                        validator: validatePassword,
                      ),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _loading ? null : _submit,
                      child: Text(_codeSent ? 'ตั้งรหัสผ่านใหม่' : 'ส่งรหัสไปที่อีเมล'),
                    ),
                    if (_codeSent)
                      TextButton(
                        onPressed: _loading ? null : () => setState(() => _codeSent = false),
                        child: const Text('เปลี่ยนอีเมล / ขอรหัสใหม่'),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
