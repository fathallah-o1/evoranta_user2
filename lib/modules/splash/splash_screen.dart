// lib/modules/splash/splash_view.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/session.dart';
import '../../app_routes.dart';

class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> with TickerProviderStateMixin {
  // الشعار
  late final AnimationController _logoCtrl;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoFade;

  // اسم التطبيق
  late final AnimationController _nameCtrl;
  late final Animation<Offset> _nameSlide;
  late final Animation<double> _nameFade;

  bool _shouldGoHome = false; // نقرّر بدري وننفّذ بعد الأنيميشن
  bool _routed = false; // حارس يمنع التنقّل مرتين

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _decideDestination(); // نحسم هل نروح Home أو Login (بدون تنقّل الآن)
  }

  void _initAnimations() {
    _logoCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _logoScale = Tween<double>(
      begin: .85,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _logoCtrl, curve: Curves.easeOutBack));
    _logoFade = CurvedAnimation(parent: _logoCtrl, curve: Curves.easeIn);
    _logoCtrl.forward();

    _nameCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1750),
    );
    _nameSlide = Tween<Offset>(
      begin: const Offset(0, -0.6),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _nameCtrl, curve: Curves.easeOutBack));
    _nameFade = CurvedAnimation(parent: _nameCtrl, curve: Curves.easeIn);

    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) _nameCtrl.forward();
    });

    // لما تخلص حركة الاسم ننفّذ التنقّل مرّة واحدة فقط
    _nameCtrl.addStatusListener((status) {
      if (status == AnimationStatus.completed) _routeNow();
    });
  }

  Future<void> _decideDestination() async {
    // تهيئة + حسم القرار مبكرًا
    await Session.init();
    final has = await Session.hasLoggedIn();
    _shouldGoHome = has;
  }

  void _routeNow() {
    if (_routed || !mounted) return;
    _routed = true;

    // تأخير خفيف عشان الأنيميشن يتهيأ
    Future.delayed(const Duration(milliseconds: 150), () {
      if (!mounted) return;
      Get.offAllNamed(_shouldGoHome ? AppRoutes.home : AppRoutes.login);
    });
  }

  @override
  void dispose() {
    _logoCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const brand = Color(0xFFFFA000);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color.fromARGB(255, 0, 0, 0),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ScaleTransition(
                scale: _logoScale,
                child: FadeTransition(
                  opacity: _logoFade,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(60),
                    child: Image.asset(
                      'assets/images/logo.png',
                      width: 120,
                      height: 120,
                      color: brand,
                      colorBlendMode: BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SlideTransition(
                position: _nameSlide,
                child: FadeTransition(
                  opacity: _nameFade,
                  child: const Text(
                    'EVORANTA',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.3,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
