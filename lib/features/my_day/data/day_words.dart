import '../../board_templates/domain/board_template.dart';
import '../domain/day_agenda.dart';

/// Actividades incluidas, y días de ejemplo para no empezar de cero.
abstract final class DayWords {
  static const myDay = DayStep(text: 'Mi día', symbol: 'Mi día');
  static const now = DayStep(text: 'Ahora', symbol: 'Ahora');
  static const next = DayStep(text: 'Después', symbol: 'Después');
  static const done = DayStep(text: 'Terminé', symbol: 'terminar');

  /// En el orden en que suelen pasar.
  static const all = [
    TemplateWord('Despertarse'),
    TemplateWord('Vestirse', search: 'vestir'),
    TemplateWord('Desayunar'),
    TemplateWord('Cepillarse los dientes', search: 'lavar dientes'),
    TemplateWord('Lavarse las manos', search: 'lavar manos'),
    TemplateWord('Escuela'),
    TemplateWord('Terapia'),
    TemplateWord('Almorzar'),
    TemplateWord('Tarea'),
    TemplateWord('Jugar'),
    TemplateWord('Dibujar'),
    TemplateWord('Música'),
    TemplateWord('Televisión'),
    TemplateWord('Lonche'),
    TemplateWord('Parque'),
    TemplateWord('Pasear'),
    TemplateWord('Piscina'),
    TemplateWord('Playa'),
    TemplateWord('Tienda'),
    TemplateWord('Supermercado'),
    TemplateWord('Médico'),
    TemplateWord('Peluquería'),
    TemplateWord('Cumpleaños'),
    TemplateWord('Carro', search: 'coche'),
    TemplateWord('Autobús'),
    TemplateWord('Casa'),
    TemplateWord('Descansar'),
    TemplateWord('Ducharse'),
    TemplateWord('Cenar'),
    TemplateWord('Cuento'),
    TemplateWord('Dormir'),
  ];

  static final examples = [
    _example(
      'Día de colegio',
      const {1, 2, 3, 4, 5},
      const [
        'Despertarse',
        'Desayunar',
        'Vestirse',
        'Cepillarse los dientes',
        'Escuela',
        'Almorzar',
        'Tarea',
        'Jugar',
        'Ducharse',
        'Cenar',
        'Cuento',
        'Dormir',
      ],
    ),
    _example(
      'Fin de semana',
      const {6, 7},
      const [
        'Despertarse',
        'Desayunar',
        'Vestirse',
        'Cepillarse los dientes',
        'Parque',
        'Almorzar',
        'Descansar',
        'Jugar',
        'Ducharse',
        'Cenar',
        'Cuento',
        'Dormir',
      ],
    ),
  ];

  static DayStep step(TemplateWord word) =>
      DayStep(text: word.text, symbol: word.search);

  static DayPlan _example(String name, Set<int> days, List<String> words) =>
      DayPlan(
        name: name,
        weekdays: days,
        steps: [
          for (final text in words)
            step(all.singleWhere((w) => w.text == text)),
        ],
      );
}
