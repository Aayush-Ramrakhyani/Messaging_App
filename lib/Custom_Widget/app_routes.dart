// Vibe — Social & Messaging App
import 'package:flutter/material.dart';

/// 3D depth slide route: outgoing page scales back in Z-space while the
/// incoming screen slides in from the right with smooth elevation.
class SlidePageRoute<T> extends PageRouteBuilder<T> {
  final Widget page;

  SlidePageRoute({required this.page})
      : super(
          pageBuilder: (_, __, ___) => page,
          transitionDuration: const Duration(milliseconds: 360),
          reverseTransitionDuration: const Duration(milliseconds: 300),
          transitionsBuilder: (_, animation, secondaryAnimation, child) {
            final enterSlide = Tween<Offset>(
              begin: const Offset(1.0, 0.0),
              end: Offset.zero,
            ).animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
            );

            final enterFade = Tween<double>(begin: 0.55, end: 1.0).animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOut),
            );

            final exitScale = Tween<double>(begin: 1.0, end: 0.94).animate(
              CurvedAnimation(
                  parent: secondaryAnimation, curve: Curves.easeOutCubic),
            );
            final exitTilt = Tween<double>(begin: 0.0, end: -0.04).animate(
              CurvedAnimation(
                  parent: secondaryAnimation, curve: Curves.easeOutCubic),
            );

            return AnimatedBuilder(
              animation: secondaryAnimation,
              builder: (_, routeChild) => Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.001)
                  ..rotateY(exitTilt.value)
                  ..scaleByDouble(exitScale.value, exitScale.value, 1.0, 1.0),
                child: routeChild,
              ),
              child: SlideTransition(
                position: enterSlide,
                child: FadeTransition(
                  opacity: enterFade,
                  child: child,
                ),
              ),
            );
          },
        );
}

/// Pure cross-fade with subtle 3D zoom-in — ideal for splash and auth.
class FadePageRoute<T> extends PageRouteBuilder<T> {
  final Widget page;

  FadePageRoute({required this.page})
      : super(
          pageBuilder: (_, __, ___) => page,
          transitionDuration: const Duration(milliseconds: 420),
          reverseTransitionDuration: const Duration(milliseconds: 300),
          transitionsBuilder: (_, animation, __, child) {
            final scale = Tween<double>(begin: 0.96, end: 1.0).animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
            );
            return FadeTransition(
              opacity: animation,
              child: ScaleTransition(scale: scale, child: child),
            );
          },
        );
}
