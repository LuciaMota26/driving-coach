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
          if (snapshot.hasError) {
            // Dedicated failure presentation is added in F001-T05.
            return const SizedBox.shrink();
          }
          final sections = snapshot.data;
          if (sections == null) {
            return const SizedBox.shrink();
          }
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
