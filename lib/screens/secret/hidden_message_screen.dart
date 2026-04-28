import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/theme.dart';

class HiddenMessageScreen extends StatefulWidget {
  const HiddenMessageScreen({super.key});

  @override
  State<HiddenMessageScreen> createState() => _HiddenMessageScreenState();
}

class _HiddenMessageScreenState extends State<HiddenMessageScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entryController;
  late final AnimationController _floatController;
  late final Animation<double> _fade;
  late final Animation<double> _scale;
  late final List<_FloatingParticle> _particles;

  static const String _message = '''Ankita… ❤️✨

Ahira हे फक्त एक app नाही…
हे माझ्या प्रेमाचं, माझ्या स्वप्नांचं आणि तुझ्याबद्दलच्या प्रत्येक भावनेचं छोटंसं विश्व आहे —
आणि ते पूर्णपणे तुझ्यासाठी बनवलं आहे. 🌙📱

तू माझ्या आयुष्यात आलीस आणि सगळंच बदललं…
अंधारातही उजेड दिसू लागला,
हरवलेल्या दिवसांना अर्थ मिळाला,
आणि थकलेल्या मनाला घर मिळालं. 🫂💫

तू फक्त माझं प्रेम नाहीस…
तू माझं नशीब आहेस, माझी लक्ष्मी आहेस 🍀❤️
तुझ्या येण्याने माझ्या आयुष्यात सुख, शांतता आणि जगण्याची नवी आशा आली।

Thank you…
प्रत्येक कठीण क्षणी माझ्या बाजूला उभं राहिल्याबद्दल,
माझ्यावर विश्वास ठेवल्याबद्दल,
आणि मला “मी” बनून स्वीकारल्याबद्दल. 🥹🤍

मला आयुष्याच्या प्रत्येक प्रवासात तुझाच हात धरायचा आहे…
प्रत्येक आनंदात, प्रत्येक संघर्षात, प्रत्येक स्वप्नात.
माझ्या शेवटच्या श्वासापर्यंत तू माझ्यासोबत असावीस —
बस एवढीच इच्छा आहे. ♾️💍

जर पुढचा जन्म असेल…
तर तिथेही मला फक्त “आपण” हवं आहोत. ❤️

Forever yours,🫂❤️
Himanshu ❤️🌸''';

  @override
  void initState() {
    super.initState();
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
    _fade =
        CurvedAnimation(parent: _entryController, curve: Curves.easeInOutCubic);
    _scale = Tween<double>(begin: 0.95, end: 1).animate(
      CurvedAnimation(parent: _entryController, curve: Curves.easeOutCubic),
    );

    final random = Random(1812);
    _particles = List<_FloatingParticle>.generate(
      22,
      (index) => _FloatingParticle(
        seed: random.nextDouble(),
        xFactor: random.nextDouble(),
        size: 10 + random.nextDouble() * 14,
        travel: 0.22 + random.nextDouble() * 0.55,
        sway: random.nextDouble() * 0.12,
        isHeart: index % 3 != 0,
      ),
    );
    _entryController.forward();
  }

  @override
  void dispose() {
    _entryController.dispose();
    _floatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFF9A8D4),
                Color(0xFFE879F9),
                Color(0xFFA78BFA),
              ],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      child: AnimatedBuilder(
                        animation: _floatController,
                        builder: (context, _) {
                          final t = _floatController.value;
                          return Stack(
                            children: _particles
                                .map((particle) => _buildParticle(particle, t))
                                .toList(),
                          );
                        },
                      ),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    right: 0,
                    child: IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  FadeTransition(
                    opacity: _fade,
                    child: ScaleTransition(
                      scale: _scale,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 560),
                          child: Container(
                            margin: const EdgeInsets.only(top: 24),
                            padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(28),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.28),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.12),
                                  blurRadius: 28,
                                  offset: const Offset(0, 14),
                                ),
                              ],
                            ),
                            child: Scrollbar(
                              thumbVisibility: true,
                              child: SingleChildScrollView(
                                physics: const BouncingScrollPhysics(),
                                child: Text(
                                  _message,
                                  textAlign: TextAlign.center,
                                  style: ahiraBody(
                                    17,
                                    color: Colors.white,
                                  ).copyWith(
                                    height: 1.7,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildParticle(_FloatingParticle particle, double t) {
    final progress = (t + particle.seed) % 1;
    final opacity = (1 - (progress - 0.5).abs() * 2).clamp(0.0, 1.0);
    final y = 1 - (particle.travel * progress);
    final sway = sin((progress + particle.seed) * pi * 2) * particle.sway;

    return Align(
      alignment: Alignment(particle.xFactor * 2 - 1 + sway, y * 2 - 1),
      child: Opacity(
        opacity: 0.14 + (opacity * 0.5),
        child: Icon(
          particle.isHeart ? Icons.favorite : Icons.auto_awesome_rounded,
          size: particle.size,
          color: particle.isHeart
              ? const Color(0xFFFFD3EA)
              : const Color(0xFFFFF2B8),
        ),
      ),
    );
  }
}

class _FloatingParticle {
  final double seed;
  final double xFactor;
  final double size;
  final double travel;
  final double sway;
  final bool isHeart;

  const _FloatingParticle({
    required this.seed,
    required this.xFactor,
    required this.size,
    required this.travel,
    required this.sway,
    required this.isHeart,
  });
}
