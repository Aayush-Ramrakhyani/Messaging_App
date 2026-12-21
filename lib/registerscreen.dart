// Vibe — Social & Messaging App
import 'package:flutter/material.dart';
import 'package:my_project1/loginscreen.dart';

/// Registration entry point — renders [VibeAuthShell] flipped to the
/// Sign Up side so direct routes and in-place 3D flips stay unified.
class MyRegistrationScreen extends StatelessWidget {
  const MyRegistrationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const VibeAuthShell(initialRegister: true);
  }
}
