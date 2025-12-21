// import 'package:flutter/material.dart';
// import 'package:flutter/scheduler.dart' show timeDilation;
// import '../../../constants/pbmc_theme.dart';
// import '../../Mother side/auth/signup.dart';
// import '../../doctorSide/Nutrition/Authentications/doctorRegistration.dart';

// class RoleSelection extends StatefulWidget {
//   const RoleSelection({Key? key}) : super(key: key);

//   @override
//   _RoleSelectionState createState() => _RoleSelectionState();
// }

// class _RoleSelectionState extends State<RoleSelection>
//     with TickerProviderStateMixin {
//   late final AnimationController _controller;
//   late final AnimationController _buttonsController;
//   Animation<Color?>? _backgroundAnimation;
//   late Animation<double> _titleAnimation;
//   late Animation<double> _subtitleAnimation;
//   late Animation<double> _logoScaleAnimation;
//   late Animation<Offset> _logoPositionAnimation;

//   // Button animations
//   final int _buttonCount = 3;
//   late List<Animation<double>> _buttonAnimations = [];
//   late List<Animation<Offset>> _buttonSlideAnimations = [];
//   late List<Animation<double>> _buttonFadeAnimations = [];

//   final List<Color> _buttonColors = [
//     Colors.pink[300]!,
//     Colors.blue[300]!,
//     Colors.purple[300]!,
//   ];
//   final List<IconData> _buttonIcons = [
//     Icons.pregnant_woman,
//     Icons.local_hospital,
//     Icons.people,
//   ];
//   final List<String> _buttonLabels = ["Mother", "Doctor", "Caretaker"];
//   final List<Widget> _buttonDestinations = [
//     const SignUpScreen(),
//     const SpecialistRegistrationScreen(),
//     // const CaretakerSignUpScreen(),
//   ];

//   @override
//   void initState() {
//     super.initState();

//     // Remove or reduce timeDilation in production
//     timeDilation = 1.0;

//     _controller = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 1800),
//     );

//     _buttonsController = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 1000),
//     );

//     // Background color animation
//     _backgroundAnimation =
//         ColorTween(
//           begin: Colors.black.withOpacity(0.2),
//           end: Colors.black.withOpacity(0.5),
//         ).animate(
//           CurvedAnimation(parent: _controller, curve: Curves.easeInOutCirc),
//         );

//     // Logo animations
//     _logoScaleAnimation = Tween<double>(begin: 0.7, end: 1.0).animate(
//       CurvedAnimation(
//         parent: _controller,
//         curve: const Interval(0.0, 0.6, curve: Curves.elasticOut),
//       ),
//     );

//     _logoPositionAnimation =
//         Tween<Offset>(begin: const Offset(0, -0.3), end: Offset.zero).animate(
//           CurvedAnimation(
//             parent: _controller,
//             curve: const Interval(0.0, 0.6, curve: Curves.easeOutBack),
//           ),
//         );

//     // Text animations
//     _titleAnimation = Tween<double>(begin: 0, end: 1).animate(
//       CurvedAnimation(
//         parent: _controller,
//         curve: const Interval(0.5, 0.8, curve: Curves.easeInOutCirc),
//       ),
//     );

//     _subtitleAnimation = Tween<double>(begin: 0, end: 1).animate(
//       CurvedAnimation(
//         parent: _controller,
//         curve: const Interval(0.6, 0.9, curve: Curves.easeInOutCirc),
//       ),
//     );

//     // Initialize button animations
//     for (int i = 0; i < _buttonCount; i++) {
//       _buttonAnimations.add(
//         Tween<double>(begin: 0.5, end: 1).animate(
//           CurvedAnimation(
//             parent: _buttonsController,
//             curve: Interval(0.1 * i, 0.4 + 0.1 * i, curve: Curves.elasticOut),
//           ),
//         ),
//       );

//       _buttonSlideAnimations.add(
//         Tween<Offset>(begin: const Offset(0, 0.5), end: Offset.zero).animate(
//           CurvedAnimation(
//             parent: _buttonsController,
//             curve: Interval(0.1 * i, 0.4 + 0.1 * i, curve: Curves.easeOutBack),
//           ),
//         ),
//       );

//       _buttonFadeAnimations.add(
//         Tween<double>(begin: 0, end: 1).animate(
//           CurvedAnimation(
//             parent: _buttonsController,
//             curve: Interval(0.1 * i, 0.4 + 0.1 * i, curve: Curves.easeIn),
//           ),
//         ),
//       );
//     }

//     _controller.forward().then((_) {
//       _buttonsController.forward();
//     });
//   }

//   @override
//   void dispose() {
//     _controller.dispose();
//     _buttonsController.dispose();
//     super.dispose();
//   }

//   Future<void> _navigateWithTransition(int index, BuildContext context) async {
//     await _buttonsController.reverse();
//     if (!mounted) return;

//     await Navigator.push(
//       context,
//       PageRouteBuilder(
//         transitionDuration: const Duration(milliseconds: 800),
//         pageBuilder: (context, animation, secondaryAnimation) =>
//             _buttonDestinations[index],
//         transitionsBuilder: (context, animation, secondaryAnimation, child) {
//           const begin = Offset(1.0, 0.0);
//           const end = Offset.zero;
//           const curve = Curves.easeInOutQuart;

//           var tween = Tween(
//             begin: begin,
//             end: end,
//           ).chain(CurveTween(curve: curve));
//           var offsetAnimation = animation.drive(tween);

//           return FadeTransition(
//             opacity: animation,
//             child: Opacity(
//               opacity: animation.value.clamp(0.0, 1.0),
//               child: SlideTransition(position: offsetAnimation, child: child),
//             ),
//           );
//         },
//       ),
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     return AnimatedBuilder(
//       animation: _controller,
//       builder: (context, child) {
//         return Scaffold(
//           body: Stack(
//             children: [
//               // Background with gradient overlay
//               PBMCTheme.buildBackground(child: Container()),

//               // Animated background overlay with gradient
//               Positioned.fill(
//                 child: DecoratedBox(
//                   decoration: BoxDecoration(
//                     color:
//                         _backgroundAnimation?.value ??
//                         Colors.black.withOpacity(0.3),
//                     gradient: LinearGradient(
//                       begin: Alignment.topCenter,
//                       end: Alignment.bottomCenter,
//                       colors: [
//                         Colors.transparent,
//                         Colors.black.withOpacity(0.8),
//                       ],
//                       stops: [0.3, 1.0],
//                     ),
//                   ),
//                 ),
//               ),

//               // Content
//               SingleChildScrollView(
//                 child: Padding(
//                   padding: const EdgeInsets.symmetric(
//                     horizontal: 24,
//                     vertical: 40,
//                   ),
//                   child: Column(
//                     mainAxisAlignment: MainAxisAlignment.center,
//                     children: [
//                       ...[
//                             // Logo with combined animations
//                             SlideTransition(
//                               position: _logoPositionAnimation,
//                               child: ScaleTransition(
//                                 scale: _logoScaleAnimation,
//                                 child: FadeTransition(
//                                   opacity: _titleAnimation,
//                                   child: Container(
//                                     decoration: BoxDecoration(
//                                       shape: BoxShape.circle,
//                                       boxShadow: [
//                                         BoxShadow(
//                                           color: Colors.white.withOpacity(0.2),
//                                           blurRadius: 30,
//                                           spreadRadius: 5,
//                                         ),
//                                       ],
//                                     ),
//                                     child: ClipRRect(
//                                       borderRadius: BorderRadius.circular(100),
//                                       child: Image.asset(
//                                         'assets/splash/logo.jpg',
//                                         height: 150,
//                                         width: 150,
//                                         fit: BoxFit.cover,
//                                       ),
//                                     ),
//                                   ),
//                                 ),
//                               ),
//                             ),
//                             const SizedBox(height: 30),
//                             // Title with fade and slight scale animation
//                             FadeTransition(
//                               opacity: _titleAnimation,
//                               child: Opacity(
//                                 opacity: _titleAnimation.value.clamp(0.0, 1.0),
//                                 child: ScaleTransition(
//                                   scale: Tween<double>(begin: 0.9, end: 1.0)
//                                       .animate(
//                                         CurvedAnimation(
//                                           parent: _controller,
//                                           curve: const Interval(
//                                             0.5,
//                                             0.8,
//                                             curve: Curves.easeOutBack,
//                                           ),
//                                         ),
//                                       ),
//                                   child: RichText(
//                                     text: TextSpan(
//                                       children: [
//                                         TextSpan(
//                                           text: "Welcome to ",
//                                           style: TextStyle(
//                                             fontSize: 28,
//                                             fontWeight: FontWeight.w300,
//                                             color: Colors.white,
//                                             letterSpacing: 1.2,
//                                           ),
//                                         ),
//                                         TextSpan(
//                                           text: "PBMC",
//                                           style: TextStyle(
//                                             fontSize: 32,
//                                             fontWeight: FontWeight.bold,
//                                             color: Colors.white,
//                                             shadows: [
//                                               Shadow(
//                                                 blurRadius: 15,
//                                                 color: Colors.white.withOpacity(
//                                                   0.3,
//                                                 ),
//                                                 offset: const Offset(0, 0),
//                                               ),
//                                             ],
//                                           ),
//                                         ),
//                                       ],
//                                     ),
//                                   ),
//                                 ),
//                               ),
//                             ),
//                             const SizedBox(height: 12),
//                             FadeTransition(
//                               opacity: _subtitleAnimation,
//                               child: Opacity(
//                                 opacity: _subtitleAnimation.value.clamp(
//                                   0.0,
//                                   1.0,
//                                 ),
//                                 child: Text(
//                                   "Select your role to continue",
//                                   style: TextStyle(
//                                     fontSize: 16,
//                                     color: Colors.white.withOpacity(0.8),
//                                     letterSpacing: 0.8,
//                                     fontWeight: FontWeight.w300,
//                                   ),
//                                 ),
//                               ),
//                             ),
//                             const SizedBox(height: 40),
//                           ] +
//                           List.generate(_buttonCount, (index) {
//                             return Padding(
//                               padding: const EdgeInsets.only(bottom: 16),
//                               child: AnimatedBuilder(
//                                 animation: _buttonsController,
//                                 builder: (context, child) {
//                                   return FadeTransition(
//                                     opacity: _buttonFadeAnimations[index],
//                                     child: Opacity(
//                                       opacity: _buttonFadeAnimations[index]
//                                           .value
//                                           .clamp(0.0, 1.0),
//                                       child: SlideTransition(
//                                         position: _buttonSlideAnimations[index],
//                                         child: ScaleTransition(
//                                           scale: _buttonAnimations[index],
//                                           child: child,
//                                         ),
//                                       ),
//                                     ),
//                                   );
//                                 },
//                                 child: _buildRoleCard(
//                                   icon: _buttonIcons[index],
//                                   label: _buttonLabels[index],
//                                   color: _buttonColors[index],
//                                   onPressed: () =>
//                                       _navigateWithTransition(index, context),
//                                 ),
//                               ),
//                             );
//                           }),
//                     ],
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         );
//       },
//     );
//   }

//   Widget _buildRoleCard({
//     required IconData icon,
//     required String label,
//     required Color color,
//     required VoidCallback onPressed,
//   }) {
//     return MouseRegion(
//       cursor: SystemMouseCursors.click,
//       child: GestureDetector(
//         onTap: onPressed,
//         child: Container(
//           height: 80, // Reduced button height
//           padding: const EdgeInsets.symmetric(horizontal: 20),
//           decoration: BoxDecoration(
//             gradient: LinearGradient(
//               begin: Alignment.topLeft,
//               end: Alignment.bottomRight,
//               colors: [color.withOpacity(0.7), color.withOpacity(0.4)],
//             ),
//             borderRadius: BorderRadius.circular(16),
//             border: Border.all(color: Colors.white.withOpacity(0.2), width: 1),
//             boxShadow: [
//               BoxShadow(
//                 color: color.withOpacity(0.3),
//                 blurRadius: 20,
//                 spreadRadius: 1,
//                 offset: const Offset(0, 10),
//               ),
//             ],
//           ),
//           child: Row(
//             children: [
//               // Icon with subtle pulse animation
//               AnimatedContainer(
//                 duration: const Duration(milliseconds: 300),
//                 padding: const EdgeInsets.all(10),
//                 decoration: BoxDecoration(
//                   color: Colors.white.withOpacity(0.15),
//                   shape: BoxShape.circle,
//                 ),
//                 child: Icon(icon, size: 24, color: Colors.white),
//               ),

//               const SizedBox(width: 16),

//               // Label with nice typography
//               Text(
//                 label,
//                 style: TextStyle(
//                   fontSize: 18,
//                   fontWeight: FontWeight.w500,
//                   color: Colors.white,
//                   letterSpacing: 0.8,
//                 ),
//               ),

//               const Spacer(),

//               // Animated arrow with subtle bounce
//               TweenAnimationBuilder<double>(
//                 tween: Tween(begin: 0, end: 1),
//                 duration: const Duration(milliseconds: 500),
//                 builder: (context, value, child) {
//                   return Transform.translate(
//                     offset: Offset(value * 4, 0),
//                     child: child,
//                   );
//                 },
//                 child: Icon(
//                   Icons.arrow_forward_ios_rounded,
//                   color: Colors.white.withOpacity(0.8),
//                   size: 16,
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show timeDilation;
import '../../../constants/pbmc_theme.dart';
import '../../Mother side/auth/signup.dart';
import '../../doctorSide/Nutrition/Authentications/doctorRegistration.dart';
import '../../careTakerSide/Authentications/caretakerRegistration.dart';

class RoleSelection extends StatefulWidget {
  const RoleSelection({Key? key}) : super(key: key);

  @override
  _RoleSelectionState createState() => _RoleSelectionState();
}

class _RoleSelectionState extends State<RoleSelection>
    with TickerProviderStateMixin {
  late final AnimationController _controller;
  late final AnimationController _buttonsController;
  Animation<Color?>? _backgroundAnimation;
  late Animation<double> _titleAnimation;
  late Animation<double> _subtitleAnimation;
  late Animation<double> _logoScaleAnimation;
  late Animation<Offset> _logoPositionAnimation;

  // Button animations
  final int _buttonCount = 3;
  late List<Animation<double>> _buttonAnimations = [];
  late List<Animation<Offset>> _buttonSlideAnimations = [];
  late List<Animation<double>> _buttonFadeAnimations = [];

  final List<Color> _buttonColors = [
    const Color(0xFF7CB8A5),
    const Color(0xFF7CB8A5),
    const Color(0xFF7CB8A5),
  ];
  final List<IconData> _buttonIcons = [
    Icons.pregnant_woman,
    Icons.local_hospital,
    Icons.people,
  ];
  final List<String> _buttonLabels = ["Mother", "Doctor", "Caretaker"];
  final List<Widget> _buttonDestinations = [
    const SignUpScreen(),
    const SpecialistRegistrationScreen(),
    const CaretakerSignUpScreen(),
  ];

  @override
  void initState() {
    super.initState();

    // Remove or reduce timeDilation in production
    timeDilation = 1.0;

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    _buttonsController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    // Background color animation
    _backgroundAnimation =
        ColorTween(
          begin: Colors.black.withOpacity(0.2),
          end: Colors.black.withOpacity(0.5),
        ).animate(
          CurvedAnimation(parent: _controller, curve: Curves.easeInOutCirc),
        );

    // Logo animations
    _logoScaleAnimation = Tween<double>(begin: 0.7, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.6, curve: Curves.elasticOut),
      ),
    );

    _logoPositionAnimation =
        Tween<Offset>(begin: const Offset(0, -0.3), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.0, 0.6, curve: Curves.easeOutBack),
          ),
        );

    // Text animations
    _titleAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.5, 0.8, curve: Curves.easeInOutCirc),
      ),
    );

    _subtitleAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.6, 0.9, curve: Curves.easeInOutCirc),
      ),
    );

    // Initialize button animations
    for (int i = 0; i < _buttonCount; i++) {
      _buttonAnimations.add(
        Tween<double>(begin: 0.5, end: 1).animate(
          CurvedAnimation(
            parent: _buttonsController,
            curve: Interval(0.1 * i, 0.4 + 0.1 * i, curve: Curves.elasticOut),
          ),
        ),
      );

      _buttonSlideAnimations.add(
        Tween<Offset>(begin: const Offset(0, 0.5), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _buttonsController,
            curve: Interval(0.1 * i, 0.4 + 0.1 * i, curve: Curves.easeOutBack),
          ),
        ),
      );

      _buttonFadeAnimations.add(
        Tween<double>(begin: 0, end: 1).animate(
          CurvedAnimation(
            parent: _buttonsController,
            curve: Interval(0.1 * i, 0.4 + 0.1 * i, curve: Curves.easeIn),
          ),
        ),
      );
    }

    _controller.forward().then((_) {
      _buttonsController.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _buttonsController.dispose();
    super.dispose();
  }

  Future<void> _navigateWithTransition(int index, BuildContext context) async {
    await _buttonsController.reverse();
    if (!mounted) return;

    await Navigator.push(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 800),
        pageBuilder: (context, animation, secondaryAnimation) =>
            _buttonDestinations[index],
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(1.0, 0.0);
          const end = Offset.zero;
          const curve = Curves.easeInOutQuart;

          var tween = Tween(
            begin: begin,
            end: end,
          ).chain(CurveTween(curve: curve));
          var offsetAnimation = animation.drive(tween);

          return FadeTransition(
            opacity: animation,
            child: SlideTransition(position: offsetAnimation, child: child),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Scaffold(
          body: Stack(
            children: [
              // Mint & Sage Green gradient background
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFF0F9F4), Color(0xFFE1F5E8)],
                  ),
                ),
              ),

              // Animated background overlay with gradient
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color:
                        _backgroundAnimation?.value ??
                        Colors.black.withOpacity(0.1),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withOpacity(0.15),
                      ],
                      stops: [0.3, 1.0],
                    ),
                  ),
                ),
              ),

              // Content
              SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 40,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Logo with combined animations
                      SlideTransition(
                        position: _logoPositionAnimation,
                        child: ScaleTransition(
                          scale: _logoScaleAnimation,
                          child: FadeTransition(
                            opacity: _titleAnimation,
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.white.withOpacity(0.2),
                                    blurRadius: 30,
                                    spreadRadius: 5,
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(100),
                                child: Image.asset(
                                  'assets/splash/logo.jpg',
                                  height: 150,
                                  width: 150,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 30),

                      // Title with fade and slight scale animation
                      FadeTransition(
                        opacity: _titleAnimation,
                        child: ScaleTransition(
                          scale: Tween<double>(begin: 0.9, end: 1.0).animate(
                            CurvedAnimation(
                              parent: _controller,
                              curve: const Interval(
                                0.5,
                                0.8,
                                curve: Curves.easeOutBack,
                              ),
                            ),
                          ),
                          child: RichText(
                            text: TextSpan(
                              children: [
                                TextSpan(
                                  text: "Welcome to ",
                                  style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w300,
                                    color: const Color(0xFF5A9B88),
                                    letterSpacing: 1.2,
                                  ),
                                ),
                                TextSpan(
                                  text: "PBMC",
                                  style: TextStyle(
                                    fontSize: 32,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF7CB8A5),
                                    shadows: [
                                      Shadow(
                                        blurRadius: 15,
                                        color: const Color(
                                          0xFF7CB8A5,
                                        ).withOpacity(0.3),
                                        offset: const Offset(0, 0),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      FadeTransition(
                        opacity: _subtitleAnimation,
                        child: Text(
                          "Select your role to continue",
                          style: TextStyle(
                            fontSize: 16,
                            color: const Color(0xFF7CB8A5).withOpacity(0.8),
                            letterSpacing: 0.8,
                            fontWeight: FontWeight.w300,
                          ),
                        ),
                      ),

                      const SizedBox(height: 40),

                      ...List.generate(_buttonCount, (index) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: AnimatedBuilder(
                            animation: _buttonsController,
                            builder: (context, child) {
                              return FadeTransition(
                                opacity: _buttonFadeAnimations[index],
                                child: SlideTransition(
                                  position: _buttonSlideAnimations[index],
                                  child: ScaleTransition(
                                    scale: _buttonAnimations[index],
                                    child: child,
                                  ),
                                ),
                              );
                            },
                            child: _buildRoleCard(
                              icon: _buttonIcons[index],
                              label: _buttonLabels[index],
                              color: _buttonColors[index],
                              onPressed: () =>
                                  _navigateWithTransition(index, context),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRoleCard({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onPressed,
        child: Container(
          height: 80, // Reduced button height
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [color.withOpacity(0.7), color.withOpacity(0.4)],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.2), width: 1),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.3),
                blurRadius: 20,
                spreadRadius: 1,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            children: [
              // Icon with subtle pulse animation
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 24, color: Colors.white),
              ),

              const SizedBox(width: 16),

              // Label with nice typography
              Text(
                label,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                  letterSpacing: 0.8,
                ),
              ),

              const Spacer(),

              // Animated arrow with subtle bounce
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 500),
                builder: (context, value, child) {
                  return Transform.translate(
                    offset: Offset(value * 4, 0),
                    child: child,
                  );
                },
                child: Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: Colors.white.withOpacity(0.8),
                  size: 16,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
