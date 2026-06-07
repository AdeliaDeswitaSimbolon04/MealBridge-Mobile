import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../config/app_colors.dart';
import '../../services/session_manager.dart';
import '../auth/login_screen.dart';
import '../donor/donor_home.dart';
import '../receiver/receiver_home.dart';
import '../admin/admin_dashboard.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _logoCtrl;
  late AnimationController _textCtrl;
  late AnimationController _floatCtrl;
  late Animation<double> _logoScale;
  late Animation<double> _logoFade;
  late Animation<Offset> _textSlide;
  late Animation<double> _textFade;
  late Animation<double> _float;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
    _logoCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _textCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    _floatCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat(reverse: true);
    _logoScale = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _logoCtrl, curve: Curves.elasticOut));
    _logoFade  = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _logoCtrl, curve: const Interval(0.0, 0.5)));
    _textSlide = Tween<Offset>(begin: const Offset(0, 0.4), end: Offset.zero).animate(CurvedAnimation(parent: _textCtrl, curve: Curves.easeOutCubic));
    _textFade  = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _textCtrl, curve: Curves.easeIn));
    _float     = Tween<double>(begin: -8.0, end: 8.0).animate(CurvedAnimation(parent: _floatCtrl, curve: Curves.easeInOut));
    _runSequence();
  }

  Future<void> _runSequence() async {
    await Future.delayed(const Duration(milliseconds: 300));
    _logoCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 500));
    _textCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 2200));
    _navigate();
  }

  Future<void> _navigate() async {
    final session = await SessionManager.getUser();
    if (!mounted) return;
    Widget dest;
    if (session == null) {
      dest = LoginScreen();
    } else {
      switch (session.role) {
        case 'donatur': dest = DonorHome(user: session); break;
        case 'admin':   dest = AdminDashboard(user: session); break;
        default:        dest = ReceiverHome(user: session);
      }
    }
    Navigator.pushReplacement(context,
        PageRouteBuilder(
          pageBuilder: (_, a, __) => dest,
          transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
          transitionDuration: const Duration(milliseconds: 600),
        ));
  }

  @override
  void dispose() {
    _logoCtrl.dispose(); _textCtrl.dispose(); _floatCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Scaffold(
      backgroundColor: AppColors.creamLight,
      body: Stack(children: [
        // BG blobs
        Positioned(top: -60, right: -60,
            child: Container(width: 250, height: 250,
                decoration: BoxDecoration(shape: BoxShape.circle,
                    color: AppColors.primaryLight.withOpacity(0.35)))),
        Positioned(bottom: -50, left: -50,
            child: Container(width: 200, height: 200,
                decoration: BoxDecoration(shape: BoxShape.circle,
                    color: AppColors.secondaryLight.withOpacity(0.3)))),
        Positioned(top: size.height * 0.42, left: -20,
            child: Container(width: 100, height: 100,
                decoration: BoxDecoration(shape: BoxShape.circle,
                    color: AppColors.primary.withOpacity(0.1)))),

        // Floating food icons
        ...List.generate(6, (i) {
          final emojis = ['🍚','🥦','🍊','🍞','🥕','🍲'];
          final xPos = [0.08, 0.82, 0.06, 0.86, 0.12, 0.80];
          final yPos = [0.14, 0.11, 0.76, 0.73, 0.44, 0.43];
          return AnimatedBuilder(
            animation: _floatCtrl,
            builder: (_, __) {
              final dy = math.sin((_floatCtrl.value * 2 * math.pi) + (i * math.pi / 3)) * 7;
              return Positioned(
                left: size.width * xPos[i],
                top: size.height * yPos[i] + dy,
                child: FadeTransition(opacity: _textFade,
                    child: Text(emojis[i], style: const TextStyle(fontSize: 26))));
            });
        }),

        // Center content
        Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          // Floating logo
          AnimatedBuilder(
            animation: _float,
            builder: (_, child) => Transform.translate(offset: Offset(0, _float.value), child: child),
            child: ScaleTransition(scale: _logoScale,
              child: FadeTransition(opacity: _logoFade,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Image.asset(
                    'assets/images/hero_illustration.png',
                    height: 280,
                    width: double.infinity,
                    fit: BoxFit.contain,
                  ),
                ))),
          ),
          const SizedBox(height: 20),
          // Text content
          SlideTransition(position: _textSlide, child: FadeTransition(opacity: _textFade,
            child: Column(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(color: AppColors.secondaryLight.withOpacity(0.45), borderRadius: BorderRadius.circular(20)),
                child: const Text('Jembatan makanan untuk sesama 🍱', style: TextStyle(fontFamily: 'Poppins', fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w500))),
              const SizedBox(height: 36),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                _sdgBadge('🌾', 'SDG 2', 'Zero Hunger', AppColors.primary),
                const SizedBox(width: 10),
                _sdgBadge('♻️', 'SDG 12', 'Responsible', AppColors.secondary),
              ]),
            ]))),
        ])),

        // Bottom loading
        Positioned(bottom: 44, left: 0, right: 0,
          child: FadeTransition(opacity: _textFade,
            child: const Column(children: [
              SizedBox(width: 28, height: 28,
                  child: CircularProgressIndicator(strokeWidth: 3, color: AppColors.primary)),
              SizedBox(height: 10),
              Text('Memuat...', style: TextStyle(fontFamily: 'Poppins', color: AppColors.subtitle, fontSize: 11)),
            ]))),
      ]),
    );
  }

  Widget _sdgBadge(String emoji, String label, String sub, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.25))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(emoji, style: const TextStyle(fontSize: 18)),
        const SizedBox(width: 6),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 11, color: color)),
          Text(sub, style: const TextStyle(fontFamily: 'Poppins', fontSize: 9, color: AppColors.subtitle)),
        ]),
      ]));
  }
}
