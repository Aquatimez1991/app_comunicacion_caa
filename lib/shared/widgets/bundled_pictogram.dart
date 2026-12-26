import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class BundledPictogram extends StatelessWidget {
  final String search;
  final double size;
  const BundledPictogram(this.search, {super.key, this.size = 40});
  static final Future<Map<String, dynamic>> catalog = rootBundle
      .loadString('assets/pictograms/catalog.json')
      .then((s) => _ready = jsonDecode(s) as Map<String, dynamic>);

  /// Ya leído: el símbolo aparece en su primer fotograma, sin parpadeo.
  static Map<String, dynamic>? _ready;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: size,
      height: size,
      child: FutureBuilder<Map<String, dynamic>>(
        future: catalog,
        initialData: _ready,
        builder: (context, state) {
          if (!state.hasData && !state.hasError) return const SizedBox();
          final path = state.data?[search]?['asset'] as String?;
          if (path == null) return const Icon(Icons.image_outlined);
          return Image.asset(
            path,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) =>
                const Icon(Icons.image_not_supported_outlined),
          );
        },
      ),
    ),
  );
}
