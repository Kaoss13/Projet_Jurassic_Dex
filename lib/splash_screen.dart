// Écran de démarrage avec animations (logo, texte, particules)
// Navigate vers HomePage après le chargement

import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'HomePage.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  // Controllers pour chaque animation
  late AnimationController _logoController;
  late AnimationController _textController;
  late AnimationController _progressController;
  late AnimationController _particleController;
  
  // Animations
  late Animation<double> _logoScale;
  late Animation<double> _logoOpacity;
  late Animation<double> _logoRotation;
  late Animation<double> _titleOpacity;
  late Animation<Offset> _titleSlide;
  late Animation<double> _subtitleOpacity;
  late Animation<double> _progressValue;
  late Animation<double> _glowAnimation;

  // Particules flottantes
  final List<_Particle> _particles = [];
  final _random = Random();

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersive);
    _initParticles();
    _initAnimations();
    _startAnimationSequence();
  }

  void _initParticles() {
    for (int i = 0; i < 20; i++) {
      _particles.add(_Particle(
        x: _random.nextDouble(),
        y: _random.nextDouble(),
        size: _random.nextDouble() * 20 + 5,
        speed: _random.nextDouble() * 0.5 + 0.2,
        opacity: _random.nextDouble() * 0.5 + 0.1,
      ));
    }
  }

  void _initAnimations() {
    // Logo avec effet élastique
    _logoController = AnimationController(duration: const Duration(milliseconds: 1500), vsync: this);
    _logoScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.elasticOut),
    );
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _logoController, curve: const Interval(0.0, 0.5, curve: Curves.easeIn)),
    );
    _logoRotation = Tween<double>(begin: -0.1, end: 0.0).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeOut),
    );

    // Texte avec slide
    _textController = AnimationController(duration: const Duration(milliseconds: 1000), vsync: this);
    _titleOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _textController, curve: const Interval(0.0, 0.6, curve: Curves.easeIn)),
    );
    _titleSlide = Tween<Offset>(begin: const Offset(0, 0.5), end: Offset.zero).animate(
      CurvedAnimation(parent: _textController, curve: Curves.easeOut),
    );
    _subtitleOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _textController, curve: const Interval(0.4, 1.0, curve: Curves.easeIn)),
    );

    // Barre de progression
    _progressController = AnimationController(duration: const Duration(milliseconds: 2000), vsync: this);
    _progressValue = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _progressController, curve: Curves.easeInOut),
    );

    // Particules en boucle
    _particleController = AnimationController(duration: const Duration(milliseconds: 3000), vsync: this)..repeat();
    _glowAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _particleController, curve: Curves.easeInOut),
    );
  }

  void _startAnimationSequence() async {
    await Future.delayed(const Duration(milliseconds: 300));
    _logoController.forward();
    await Future.delayed(const Duration(milliseconds: 800));
    _textController.forward();
    await Future.delayed(const Duration(milliseconds: 500));
    _progressController.forward();
    await Future.delayed(const Duration(milliseconds: 2500));
    
    if (mounted) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => const HomePage(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween<double>(begin: 1.1, end: 1.0).animate(
                  CurvedAnimation(parent: animation, curve: Curves.easeOut),
                ),
                child: child,
              ),
            );
          },
          transitionDuration: const Duration(milliseconds: 800),
        ),
      );
    }
  }

  @override
  void dispose() {
    _logoController.dispose();
    _textController.dispose();
    _progressController.dispose();
    _particleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFF0B3D02),
              const Color(0xFF1B5E20),
              const Color(0xFF2E7D32),
              const Color(0xFF0B3D02),
            ],
            stops: const [0.0, 0.3, 0.7, 1.0],
          ),
        ),
        child: Stack(
          children: [
            ..._buildParticles(),
            _buildDecorativeCircles(),
            SafeArea(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Spacer(flex: 2),
                    _buildAnimatedLogo(),
                    const SizedBox(height: 40),
                    _buildAnimatedTitle(),
                    const SizedBox(height: 8),
                    _buildAnimatedSubtitle(),
                    const Spacer(flex: 2),
                    _buildProgressIndicator(),
                    const SizedBox(height: 16),
                    _buildLoadingText(),
                    const Spacer(flex: 1),
                    _buildFooter(),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildParticles() {
    return _particles.map((particle) {
      return AnimatedBuilder(
        animation: _particleController,
        builder: (context, child) {
          final yOffset = (particle.y + _particleController.value * particle.speed) % 1.0;
          return Positioned(
            left: particle.x * MediaQuery.of(context).size.width,
            top: yOffset * MediaQuery.of(context).size.height,
            child: Opacity(
              opacity: particle.opacity * _glowAnimation.value,
              child: Container(
                width: particle.size,
                height: particle.size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.3),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.greenAccent.withOpacity(0.3),
                      blurRadius: particle.size,
                      spreadRadius: particle.size / 2,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    }).toList();
  }

  Widget _buildDecorativeCircles() {
    return AnimatedBuilder(
      animation: _glowAnimation,
      builder: (context, child) {
        return Stack(
          children: [
            Positioned(
              top: -100, right: -100,
              child: Container(
                width: 300, height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.green.withOpacity(0.1 * _glowAnimation.value),
                ),
              ),
            ),
            Positioned(
              bottom: -150, left: -100,
              child: Container(
                width: 400, height: 400,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.green.withOpacity(0.08 * _glowAnimation.value),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildAnimatedLogo() {
    return AnimatedBuilder(
      animation: _logoController,
      builder: (context, child) {
        return Transform.rotate(
          angle: _logoRotation.value,
          child: Transform.scale(
            scale: _logoScale.value,
            child: Opacity(
              opacity: _logoOpacity.value,
              child: Container(
                width: 220, height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.greenAccent.withOpacity(0.4 * _glowAnimation.value),
                      blurRadius: 30, spreadRadius: 10,
                    ),
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 20, offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/images/splash_jurassicdex.png',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Image.asset(
                      'assets/images/LogoJurassicDex.png',
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Text('🦕', style: TextStyle(fontSize: 80)),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAnimatedTitle() {
    return AnimatedBuilder(
      animation: _textController,
      builder: (context, child) {
        return SlideTransition(
          position: _titleSlide,
          child: Opacity(
            opacity: _titleOpacity.value,
            child: ShaderMask(
              shaderCallback: (bounds) => LinearGradient(
                colors: [Colors.white, Colors.greenAccent.shade100, Colors.white],
              ).createShader(bounds),
              child: const Text(
                'JurassicDex',
                style: TextStyle(
                  fontSize: 42, fontWeight: FontWeight.bold, color: Colors.white,
                  letterSpacing: 2,
                  shadows: [Shadow(color: Colors.black45, blurRadius: 10, offset: Offset(2, 2))],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAnimatedSubtitle() {
    return AnimatedBuilder(
      animation: _textController,
      builder: (context, child) {
        return Opacity(
          opacity: _subtitleOpacity.value,
          child: Text(
            '🦕 Encyclopedie des Dinosaures 🦖',
            style: TextStyle(fontSize: 16, color: Colors.white.withOpacity(0.9), letterSpacing: 1, fontWeight: FontWeight.w300),
          ),
        );
      },
    );
  }

  Widget _buildProgressIndicator() {
    return AnimatedBuilder(
      animation: _progressController,
      builder: (context, child) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 60),
          child: Container(
            height: 6,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(3),
              color: Colors.white.withOpacity(0.2),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: _progressValue.value,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(3),
                  gradient: LinearGradient(colors: [Colors.greenAccent.shade400, Colors.greenAccent.shade200, Colors.white]),
                  boxShadow: [BoxShadow(color: Colors.greenAccent.withOpacity(0.6), blurRadius: 10, spreadRadius: 1)],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLoadingText() {
    return AnimatedBuilder(
      animation: _progressController,
      builder: (context, child) {
        final messages = ['Reveil des dinosaures...', 'Chargement du Dex...', 'Preparation des fossiles...', 'Bienvenue !'];
        final index = (_progressValue.value * (messages.length - 1)).floor();
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: Text(
            messages[index.clamp(0, messages.length - 1)],
            key: ValueKey(index),
            style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 14, fontStyle: FontStyle.italic),
          ),
        );
      },
    );
  }

  Widget _buildFooter() {
    return AnimatedBuilder(
      animation: _textController,
      builder: (context, child) {
        return Opacity(
          opacity: _subtitleOpacity.value * 0.6,
          child: Column(
            children: [
              Text('v1.0.0', style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12)),
              const SizedBox(height: 4),
              Text('Made with Flutter', style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12)),
            ],
          ),
        );
      },
    );
  }
}

// Représente une particule décorative
class _Particle {
  final double x;
  final double y;
  final double size;
  final double speed;
  final double opacity;
  _Particle({required this.x, required this.y, required this.size, required this.speed, required this.opacity});
}
