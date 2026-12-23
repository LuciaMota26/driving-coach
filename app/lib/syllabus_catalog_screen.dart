import 'package:flutter/material.dart';

import 'syllabus_catalog.dart';

class SyllabusCatalogScreen extends StatefulWidget {
  const SyllabusCatalogScreen({super.key, this.readAsset});

  final Future<String> Function()? readAsset;

  @override
  State<SyllabusCatalogScreen> createState() => _SyllabusCatalogScreenState();
}

class _SyllabusCatalogScreenState extends State<SyllabusCatalogScreen> {
  late final Future<List<SyllabusSection>> _catalogFuture;

  @override
  void initState() {
    super.initState();
    _catalogFuture = loadSyllabusCatalog(
      widget.readAsset ?? () => readSyllabusCatalogAsset(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Temario')),
      body: FutureBuilder<List<SyllabusSection>>(
        future: _catalogFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || snapshot.data == null) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('No se pudo cargar el temario.'),
              ),
            );
          }
          final sections = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final section in sections) _SectionView(section: section),
            ],
          );
        },
      ),
    );
  }
}

class _SectionView extends StatelessWidget {
  const _SectionView({required this.section});

  final SyllabusSection section;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Text(section.label, style: theme.textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(section.heading, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final topic in section.topics)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${topic.id}.'),
                const SizedBox(width: 8),
                Expanded(child: Text(topic.title)),
              ],
            ),
          ),
      ],
    );
  }
}
