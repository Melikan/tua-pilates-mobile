import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tua_pilates_mobil/services/auth_service.dart';
import 'package:tua_pilates_mobil/screens/web_kayit_ekrani.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final AuthService _auth = AuthService();
  final _formKey = GlobalKey<FormState>();
  bool _isLogin = true;
  bool _loading = false;

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _fullNameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _showSnackBar(String message, {bool isError = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? Theme.of(context).colorScheme.error
            : Colors.green.shade600,
      ),
    );
  }

  // ------------------- Kayıt/Giriş Fonksiyonu -------------------
  Future<void> _submitForm() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    try {
      if (_isLogin) {
        // Giriş işlemi
        await _auth.signInWithEmail(
          _emailController.text.trim(),
          _passwordController.text.trim(),
        );
      } else {
        // DÜZELTİLMİŞ KAYIT İŞLEMİ
        await _auth.registerWithEmail(
          _emailController.text.trim(),
          _passwordController.text.trim(),
          _fullNameController.text.trim(),
          _phoneController.text.trim(),
          // "packages: []" parametresi buradan kaldırıldı.
        );
      }
    } on Exception catch (e) {
      _showSnackBar(e.toString().replaceFirst('Exception: ', ''));
    }

    if (mounted) setState(() => _loading = false);
  }

  Future<void> _showPasswordResetDialog() async {
    final resetEmailController =
        TextEditingController(text: _emailController.text);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Şifre Sıfırlama'),
        content: TextField(
          controller: resetEmailController,
          keyboardType: TextInputType.emailAddress,
          decoration:
              const InputDecoration(labelText: 'Kayıtlı E-posta Adresiniz'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (resetEmailController.text.trim().isEmpty) {
                _showSnackBar('Lütfen bir e-posta adresi girin.');
                return;
              }
              try {
                await _auth
                    .sendPasswordResetEmail(resetEmailController.text.trim());
                if (!mounted) return;
                Navigator.of(context).pop();
                _showSnackBar(
                  'Şifre sıfırlama linki e-posta adresinize gönderildi.',
                  isError: false,
                );
              } on Exception catch (e) {
                if (!mounted) return;
                Navigator.of(context).pop();
                _showSnackBar(e.toString().replaceFirst('Exception: ', ''));
              }
            },
            child: const Text('Gönder'),
          ),
        ],
      ),
    );
  }

  void _toggleFormType() {
    setState(() {
      _isLogin = !_isLogin;
      _formKey.currentState?.reset();
    });
  }

  @override
  Widget build(BuildContext context) {
    final inputDecoration = InputDecoration(
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      filled: true,
      fillColor: Colors.grey.shade200,
    );

    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Image.asset('assets/logo.png', height: 120),
                const SizedBox(height: 20),
                Text(
                  _isLogin ? 'Hoş Geldiniz' : 'Hesap Oluşturun',
                  textAlign: TextAlign.center,
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 30),
                if (!_isLogin)
                  TextFormField(
                    controller: _fullNameController,
                    decoration: inputDecoration.copyWith(labelText: 'Ad Soyad'),
                    validator: (value) => value!.isEmpty
                        ? 'Lütfen adınızı ve soyadınızı girin'
                        : null,
                  ),
                if (!_isLogin) const SizedBox(height: 12),
                TextFormField(
                  controller: _emailController,
                  decoration: inputDecoration.copyWith(labelText: 'E-posta'),
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  textCapitalization: TextCapitalization.none,
                  validator: (value) => value == null || !value.contains('@')
                      ? 'Geçerli bir e-posta girin'
                      : null,
                ),
                const SizedBox(height: 12),
                if (!_isLogin)
                  TextFormField(
                    controller: _phoneController,
                    decoration: inputDecoration.copyWith(
                        labelText: 'Telefon Numarası (5xxxxxxxxx)'),
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(11),
                    ],
                    validator: (value) => value == null || value.length < 10
                        ? 'Geçerli bir telefon numarası girin'
                        : null,
                  ),
                if (!_isLogin) const SizedBox(height: 12),
                TextFormField(
                  controller: _passwordController,
                  decoration: inputDecoration.copyWith(labelText: 'Şifre'),
                  obscureText: true,
                  validator: (value) => value == null || value.length < 6
                      ? 'Şifre en az 6 karakter olmalı'
                      : null,
                ),
                if (_isLogin)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _showPasswordResetDialog,
                      child: const Text('Şifremi Unuttum?'),
                    ),
                  ),
                const SizedBox(height: 10),
                _loading
                    ? const Center(child: CircularProgressIndicator())
                    : ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _submitForm,
                        child: Text(_isLogin ? 'Giriş Yap' : 'Kayıt Ol'),
                      ),
                TextButton(
                  onPressed: () {
                    if (_isLogin) {
                      // WebView'i parametresiz olarak aç
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) =>
                              const WebKayitEkrani(), // URL parametresi kaldırıldı
                        ),
                      );
                    } else {
                      _toggleFormType();
                    }
                  },
                  child: Text(_isLogin
                      ? 'Hesabınız yok mu? Kayıt Olun'
                      : 'Zaten bir hesabınız var mı? Giriş Yapın'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
