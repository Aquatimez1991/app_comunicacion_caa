import '../../../../shared/models/pictograma.dart';

int _legacyPriority(String? color) => switch (color?.toUpperCase()) {
  '#FFF3B0' => 1,
  '#B0F2B6' => 2,
  '#FFD1A9' => 3,
  '#A9DDF9' => 4,
  _ => 5,
};

/// Reproduce el orden visible anterior una sola vez. Después se conserva por ID,
/// incluidos huecos de símbolos retirados; los nuevos se añaden al final.
List<int> preserveBoardOrder(
  List<Pictograma> pictures,
  List<int>? saved, {
  required bool legacy,
}) {
  if (saved != null) {
    final result = saved.toSet().toList();
    final known = result.toSet();
    result.addAll(
      pictures.where((p) => !known.contains(p.id)).map((p) => p.id),
    );
    return result;
  }
  final initial = [...pictures];
  if (legacy) {
    initial.sort(
      (a, b) => _legacyPriority(
        a.colorFondoHex,
      ).compareTo(_legacyPriority(b.colorFondoHex)),
    );
  }
  return initial.map((p) => p.id).toList();
}

/// Cambia un símbolo por un espacio reservado sin nombre. Usa un número
/// negativo: Isar nunca se lo dará a otro símbolo.
List<int> vacateSlot(List<int> order, int id) {
  final hole = order.fold(0, (n, slot) => slot < n ? slot : n) - 1;
  return [for (final slot in order) slot == id ? hole : slot];
}
