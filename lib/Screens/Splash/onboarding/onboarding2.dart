import 'package:flutter/material.dart';
import '../../../constants/pbmc_theme.dart';
import 'onboarding3.dart';
import 'package:flutter/animation.dart';

class Onboarding2 extends StatefulWidget {
  @override
  _Onboarding2State createState() => _Onboarding2State();
}

class _Onboarding2State extends State<Onboarding2> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _iconAnimation;
  late Animation<double> _textAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 1500),
    );

    _iconAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Interval(0.0, 0.5, curve: Curves.elasticOut),
      ),
    );

    _textAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Interval(0.5, 1.0, curve: Curves.easeIn),
      ),
    );

    _controller.forward();
    //
    // // Auto-navigate after 5 seconds
    // Future.delayed(Duration(seconds: 5), () {
    //   Navigator.pushReplacement(
    //     context,
    //     PageRouteBuilder(
    //       transitionDuration: Duration(milliseconds: 1000),
    //       pageBuilder: (_, __, ___) => Onboarding3(),
    //       transitionsBuilder: (_, animation, __, child) {
    //         return FadeTransition(
    //           opacity: Tween<double>(begin: 0.0, end: 1.0).animate(
    //             CurvedAnimation(
    //               parent: animation,
    //               curve: Curves.easeInOut,
    //             ),
    //           ),
    //           child: SlideTransition(
    //             position: Tween<Offset>(
    //               begin: Offset(1.0, 0.0),
    //               end: Offset.zero,
    //             ).animate(animation),
    //             child: child,
    //           ),
    //         );
    //       },
    //     ),
    //   );
    // });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ScaleTransition(
                scale: _iconAnimation,
                child: Icon(
                  Icons.medical_services,
                  size: 100,
                  color: PBMCTheme.accentColor,
                ),
              ),
              SizedBox(height: 30),
              FadeTransition(
                opacity: _textAnimation,
                child: Column(
                  children: [
                    Text(
                      "24/7 Medical & Therapy Access",
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: PBMCTheme.accentColor,
                      ),
                    ),
                    SizedBox(height: 15),
                    Text(
                      "Consult psychiatrists, doctors, and nutritionists anytime.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: PBMCTheme.accentColor.withOpacity(0.8),
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
  }
}
