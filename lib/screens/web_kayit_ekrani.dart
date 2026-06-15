import 'dart:async';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class WebKayitEkrani extends StatefulWidget {
  const WebKayitEkrani({super.key});

  @override
  State<WebKayitEkrani> createState() => _WebKayitEkraniState();
}

class _WebKayitEkraniState extends State<WebKayitEkrani> {
  late final WebViewController _controller;
  Timer? _authCheckTimer;
  bool _isLoading = true;

  // GİRİŞ/KAYIT FORMUNU İÇEREN ANA KUTUNUN (div) SELECTOR'Ü (Bu çalışıyordu)
  final String authFormSelector = '#root > div > div > div > form > button';

  // WEB SİTENİN ANA SAYFA URL'Sİ
  final String siteUrl = 'https://tuapilatesstudio.com/';

  // --------------------------------------------------------------------

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (String url) async {
            setState(() {
              _isLoading = false;
            });
            // Sayfa yüklendikten sonra sırayla, yazısından tanıyarak tıkla
            await _performClicksByText();
            // Tıklamalar bittikten sonra formu dinlemeye başla
            startAuthCheckTimer();
          },
        ),
      )
      ..loadRequest(Uri.parse(siteUrl));
  }

  /// Bir elementi üzerindeki YAZIDAN bulup tıklayan "AVCI" fonksiyonu
  Future<void> _clickElementByText(String text) async {
    // Bu JavaScript kodu, sayfadaki tüm butonları ve linkleri kontrol eder,
    // içindeki yazı aradığımızla eşleşiyorsa tıklar.
    String script = '''
      (function() {
        let elements = document.querySelectorAll('button, a, div');
        for (let i = 0; i < elements.length; i++) {
          // trim() ile başındaki/sonundaki boşlukları temizleyerek karşılaştır
          if (elements[i].innerText.trim() === '$text') {
            elements[i].click();
            return true; // Bulunca tıkla ve true döndür
          }
        }
        return false; // Bulamazsa false döndür
      })();
    ''';

    for (int i = 0; i < 20; i++) {
      // 10 saniye boyunca ara
      if (!mounted) return;

      final result = await _controller.runJavaScriptReturningResult(script);

      if (result.toString() == 'true') {
        debugPrint("✔ BULUNDU ve TIKLANDI: '$text'");
        return; // İşlem başarılı, döngüden çık.
      }
      await Future.delayed(const Duration(milliseconds: 500));
    }
    debugPrint(
        "❌ BULUNAMADI: '$text' yazan buton 10 saniye içinde bulunamadı.");
  }

  /// Tıklama işlemlerini YAZIYA GÖRE sırasıyla yönetir.
  Future<void> _performClicksByText() async {
    await Future.delayed(const Duration(seconds: 1)); // React'e zaman tanı

    // 1. Üzerinde "Giriş Yap / Kayıt Ol" yazan butona tıkla
    await _clickElementByText('Giriş Yap / Kayıt Ol');

    await Future.delayed(const Duration(milliseconds: 500)); // Geçiş için bekle

    // 2. Üzerinde "Hesabın yok mu? Kayıt Ol" yazan butona tıkla
    await _clickElementByText('Hesabın yok mu? Kayıt Ol');
  }

  void startAuthCheckTimer() {
    _authCheckTimer?.cancel();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    _authCheckTimer = Timer.periodic(const Duration(seconds: 2), (timer) async {
      if (!mounted) {
        timer.cancel();
        return;
      }

      final result = await _controller.runJavaScriptReturningResult(
          '!document.querySelector(`$authFormSelector`)');

      // JavaScript'ten dönen sonucun string veya boolean olmasına karşın en güvenli kontrol
      if (result.toString() == 'true') {
        timer.cancel();
        messenger.showSnackBar(
          const SnackBar(
            content:
                Text('İşlem başarılı! Giriş ekranına yönlendiriliyorsunuz...'),
            backgroundColor: Colors.green,
          ),
        );
        await Future.delayed(const Duration(seconds: 1));
        if (navigator.canPop()) {
          navigator.pop();
        }
      }
    });
  }

  @override
  void dispose() {
    _authCheckTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hesap Oluştur'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading) const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }
}
