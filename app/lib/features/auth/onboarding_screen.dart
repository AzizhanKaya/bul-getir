import 'package:material_ui/material_ui.dart';

/// TODO(ajan): Bu ekran henüz yazılmadı (iskelet).
class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hoş geldin')),
      body: const Center(child: Text('Hoş geldin (yapım aşamasında)')),
    );
  }
}
