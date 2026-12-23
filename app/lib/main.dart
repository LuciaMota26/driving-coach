import 'package:flutter/material.dart';

import 'syllabus_catalog_screen.dart';

void main() {
  runApp(const DrivingCoachApp());
}

class DrivingCoachApp extends StatelessWidget {
  const DrivingCoachApp({super.key, this.readAsset});

  final Future<String> Function()? readAsset;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DrivingCoach',
      home: HomeScreen(readAsset: readAsset),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, this.readAsset});

  final Future<String> Function()? readAsset;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('DrivingCoach')),
      body: Center(
        child: FilledButton(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (context) =>
                    SyllabusCatalogScreen(readAsset: readAsset),
              ),
            );
          },
          child: const Text('Temario'),
        ),
      ),
    );
  }
}
