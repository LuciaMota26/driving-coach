import 'package:flutter/material.dart';

import 'syllabus_catalog_screen.dart';

void main() {
  runApp(const DrivingCoachApp());
}

class DrivingCoachApp extends StatelessWidget {
  const DrivingCoachApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(title: 'DrivingCoach', home: HomeScreen());
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('DrivingCoach')),
      body: Center(
        child: FilledButton(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (context) => const SyllabusCatalogScreen(),
              ),
            );
          },
          child: const Text('Temario'),
        ),
      ),
    );
  }
}
