import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_comunicacion_caa/core/audio/audio_service.dart';
import 'package:app_comunicacion_caa/features/my_day/application/day_controller.dart';
import 'package:app_comunicacion_caa/features/my_day/data/day_store.dart';
import 'package:app_comunicacion_caa/features/my_day/data/day_words.dart';
import 'package:app_comunicacion_caa/features/my_day/domain/board_words.dart';
import 'package:app_comunicacion_caa/features/my_day/domain/day_agenda.dart';
import 'package:app_comunicacion_caa/shared/models/tablero.dart';
import 'support/fakes.dart';

/// Miércoles.
final today = DateTime(2026, 3, 4, 9);
final tomorrow = DateTime(2026, 3, 5, 9);

DayAgenda sample([
  List<String> words = const ['Uno', 'Dos', 'Tres', 'Cuatro'],
]) => const DayAgenda().addPlan(
  DayPlan(
    name: 'Colegio',
    weekdays: const {1, 2, 3, 4, 5},
    steps: [for (final word in words) DayStep(text: word)],
  ),
);

extension on DayAgenda {
  List<String> shown([DateTime? date]) => [
    for (final e in day(date ?? today).entries)
      '${switch (e.status) {
        DayStatus.done => '✓',
        DayStatus.skipped => '✗',
        DayStatus.pending => '',
      }}${e.step.text}',
  ];
  String? now([DateTime? date]) => day(date ?? today).current?.step.text;
  int id(String text) =>
      day(today).entries.firstWhere((e) => e.step.text == text).step.id;
}

class FailingDayStore extends DayStore {
  bool failLoad = false;
  @override
  Future<DayAgenda> load(int profileId) => failLoad
      ? Future.error(const FormatException('roto'))
      : Future.value(sample());
  @override
  Future<void> save(int profileId, DayAgenda value) =>
      Future.error(const FileSystemException('sin espacio'));
}

void main() {
  group('agenda', () {
    test(
      '«Terminé» avanza y «Deshacer» vuelve, tantas veces como haga falta',
      () {
        var agenda = sample();
        expect(agenda.now(), 'Uno');
        expect(agenda.day(today).following!.step.text, 'Dos');
        expect(agenda.day(today).canUndo, isFalse);
        expect(identical(agenda.undo(today), agenda), isTrue);
        agenda = agenda.finish(today).finish(today);
        expect(agenda.shown(), ['✓Uno', '✓Dos', 'Tres', 'Cuatro']);
        agenda = agenda.undo(today).undo(today);
        expect(agenda.now(), 'Uno');
        for (var i = 0; i < 4; i++) {
          agenda = agenda.finish(today);
        }
        expect(agenda.now(), isNull);
        expect(agenda.day(today).following, isNull);
        expect(identical(agenda.finish(today), agenda), isTrue);
        expect(agenda.undo(today).now(), 'Cuatro');
      },
    );

    test('al día siguiente empieza de nuevo, sin cambios ni historial', () {
      var agenda = sample();
      agenda = agenda
          .finish(today)
          .toggleSkipped(today, agenda.id('Tres'))
          .addToday(today, [const DayStep(text: 'Médico')]);
      expect(agenda.day(today).changed, isTrue);
      expect(agenda.shown(tomorrow), ['Uno', 'Dos', 'Tres', 'Cuatro']);
      expect(agenda.day(tomorrow).changed, isFalse);
      final saved = jsonEncode(agenda.finish(tomorrow).toJson());
      expect(saved, isNot(contains('2026-3-4')));
      expect(saved, isNot(contains('Médico')));
    });

    test('«Hoy no» salta la actividad y la deja a la vista', () {
      var agenda = sample();
      agenda = agenda.toggleSkipped(today, agenda.id('Dos'));
      expect(agenda.shown(), ['Uno', '✗Dos', 'Tres', 'Cuatro']);
      expect(agenda.day(today).following!.step.text, 'Tres');
      expect(agenda.day(today).cancelled.single.step.text, 'Dos');
      agenda = agenda.finish(today);
      expect(agenda.now(), 'Tres');
      // Sigue avisando mientras el niño aún podría esperarla.
      expect(agenda.day(today).cancelled, hasLength(1));
      agenda = agenda.finish(today);
      expect(agenda.day(today).cancelled, isEmpty);
      // Deshacer no se detiene en lo que hoy no toca.
      expect(agenda.undo(today).undo(today).now(), 'Uno');
      agenda = agenda.toggleSkipped(today, agenda.id('Dos'));
      expect(agenda.now(), 'Dos');
    });

    test('un adulto puede corregir por dónde va', () {
      var agenda = sample();
      agenda = agenda.goTo(today, agenda.id('Tres'));
      expect(agenda.shown(), ['✓Uno', '✓Dos', 'Tres', 'Cuatro']);
      expect(agenda.undo(today).now(), 'Dos');
      agenda = agenda.goTo(today, agenda.id('Uno'));
      expect(agenda.day(today).canUndo, isFalse);
      // Lo que se había quitado de hoy vuelve si es lo que toca.
      agenda = agenda
          .toggleSkipped(today, agenda.id('Dos'))
          .goTo(today, agenda.id('Dos'));
      expect(agenda.shown(), ['✓Uno', 'Dos', 'Tres', 'Cuatro']);
    });

    test('lo añadido hoy va después de lo que toca ahora', () {
      var agenda = sample().finish(today).addToday(today, [
        const DayStep(text: 'Médico'),
        const DayStep(text: 'Tienda'),
      ]);
      expect(agenda.shown(), [
        '✓Uno',
        'Dos',
        'Médico',
        'Tienda',
        'Tres',
        'Cuatro',
      ]);
      expect(agenda.day(today).entries[2].added, isTrue);
      expect(agenda.plans.single.steps, hasLength(4));
      agenda = agenda
          .moveToday(today, 3, -1)
          .removeToday(today, agenda.id('Médico'));
      expect(agenda.shown(), ['✓Uno', 'Dos', 'Tienda', 'Tres', 'Cuatro']);
      agenda = agenda.restoreToday(today);
      expect(agenda.shown(), ['✓Uno', 'Dos', 'Tres', 'Cuatro']);
      expect(agenda.day(today).changed, isFalse);
    });

    test('cada día de la semana tiene un solo plan', () {
      final saturday = DateTime(2026, 3, 7);
      var agenda = sample();
      expect(agenda.day(saturday).entries, isEmpty);
      expect(agenda.isUsed(saturday), isTrue);
      agenda = agenda.addPlan(
        const DayPlan(
          name: 'Casa',
          weekdays: {5, 6, 7},
          steps: [DayStep(text: 'Parque')],
        ),
      );
      // El viernes ya era de colegio.
      expect(agenda.plans[1].weekdays, {6, 7});
      agenda = agenda.toggleWeekday(agenda.plans[1].id, 3);
      expect(agenda.plans[0].weekdays, {1, 2, 4, 5});
      expect(agenda.shown(), ['Parque']);
      agenda = agenda.toggleWeekday(agenda.plans[1].id, 3);
      expect(agenda.day(today).entries, isEmpty);
      // También se puede preparar solo hoy.
      agenda = agenda.addToday(today, [const DayStep(text: 'Pasear')]);
      expect(agenda.now(), 'Pasear');
    });

    test('los días se cambian sin repetir números', () {
      var agenda = sample();
      final plan = agenda.plans.single.id;
      agenda = agenda
          .addSteps(plan, [const DayStep(text: 'Uno')])
          .moveStep(plan, 4, -1)
          .moveStep(plan, 0, -1)
          .renamePlan(plan, 'Clases');
      expect(agenda.shown(), ['Uno', 'Dos', 'Tres', 'Uno', 'Cuatro']);
      expect(agenda.plans.single.name, 'Clases');
      // La misma actividad dos veces: terminar una no termina la otra.
      agenda = agenda.finish(today);
      expect(agenda.shown(), ['✓Uno', 'Dos', 'Tres', 'Uno', 'Cuatro']);
      agenda = agenda.removeStep(plan, agenda.plans.single.steps[3].id);
      expect(agenda.shown(), ['✓Uno', 'Dos', 'Tres', 'Cuatro']);
      final ids = agenda
          .addPlan(DayWords.examples.first)
          .plans
          .expand((p) => [p.id, ...p.steps.map((s) => s.id)])
          .toList();
      expect(ids.toSet(), hasLength(ids.length));
      expect(agenda.removePlan(plan).isUsed(today), isFalse);
    });

    test('se guarda y se recupera entera', () async {
      final folder = await Directory.systemTemp.createTemp('tuki_day_');
      addTearDown(() => folder.delete(recursive: true));
      final store = DayStore(directory: folder);
      expect((await store.load(1)).plans, isEmpty);
      var agenda = sample().show(wholeDay: true).finish(today);
      agenda = agenda.toggleSkipped(today, agenda.id('Tres')).addToday(today, [
        const DayStep(text: 'Médico', picture: 8, symbol: 'Médico'),
      ]);
      await store.save(1, agenda);
      final loaded = await DayStore(directory: folder).load(1);
      expect(loaded.toJson(), agenda.toJson());
      expect(loaded.shown(), ['✓Uno', 'Dos', 'Médico', '✗Tres', 'Cuatro']);
      expect((await store.load(2)).plans, isEmpty);
      // Un archivo dañado no se confunde con «nada preparado».
      await File('${folder.path}/day_plans/1.json').writeAsString('[');
      await expectLater(store.load(1), throwsFormatException);
    });

    test('borrar un pictograma no deja señalando a otro', () {
      var agenda = const DayAgenda().addPlan(
        const DayPlan(
          name: 'Día',
          weekdays: {3},
          steps: [
            DayStep(text: 'Viejo', picture: 5),
            DayStep(text: 'Pan'),
          ],
        ),
      );
      agenda = agenda.addToday(today, [const DayStep(text: 'Hoy', picture: 6)]);
      expect(agenda.uses(5), isTrue);
      expect(agenda.uses(6), isTrue);
      agenda = agenda.detach(5, 'Natación').detach(6, 'Hoy');
      expect(agenda.uses(5) || agenda.uses(6), isFalse);
      expect(agenda.shown(), ['Natación', 'Hoy', 'Pan']);
      expect(agenda.shown(DateTime(2026, 3, 11)), ['Natación', 'Pan']);
    });
  });

  test('cada actividad usa lo que el niño ya conoce', () {
    final folder = picture(1, 'Comida')
      ..abreTableroDestino.value = (Tablero()..id = 2);
    final school = picture(2, 'Mi cole', path: '/foto.jpg');
    final words = BoardWords([
      folder,
      school,
      picture(3, 'medico', path: '/a.png'),
      picture(4, 'Médico', path: '/b.png'),
    ]);
    expect(words.all, isNot(contains(folder)));
    // Por su número, aunque haya cambiado de nombre.
    final renamed = words.find(const DayStep(text: 'Escuela', picture: 2));
    expect((renamed.text, renamed.picture), ('Mi cole', school));
    // Por el nombre, sin tildes; la primera es la del tablero principal.
    expect(
      words.find(const DayStep(text: 'Médico', symbol: 'Médico')).picture!.id,
      3,
    );
    // Una carpeta no es una actividad.
    final included = words.find(
      const DayStep(text: 'Comida', picture: 1, symbol: 'comer'),
    );
    expect((included.picture, included.symbol), (null, 'comer'));
    expect(words.link(const DayStep(text: 'MÉDICO', symbol: 'x')).picture, 3);
  });

  test('los ejemplos cubren la semana con actividades incluidas', () {
    final days = [for (final p in DayWords.examples) ...p.weekdays]..sort();
    expect(days, [1, 2, 3, 4, 5, 6, 7]);
    final names = DayWords.all.map((w) => w.text);
    expect(names.toSet(), hasLength(names.length));
    for (final plan in DayWords.examples) {
      expect(plan.steps.every((s) => s.symbol != null), isTrue);
    }
  });

  group('voz del día', () {
    late FakeSpeech speech;
    late DateTime now;
    late Directory folder;
    late DayStore store;
    DayController create([DayStore? other]) => DayController(
      profileId: 1,
      audio: AudioService.testing(speech),
      store: other ?? store,
      clock: () => now,
    );
    setUp(() async {
      speech = FakeSpeech();
      now = today;
      folder = await Directory.systemTemp.createTemp('tuki_day_voice_');
      store = DayStore(directory: folder);
      await store.save(1, sample(['Desayunar', 'Escuela', 'Jugar']));
    });
    tearDown(() async {
      await store.flush();
      await folder.delete(recursive: true);
    });

    test('«Terminé» dice lo que viene, con la voz de su familia', () async {
      final day = create();
      await day.load([
        picture(7, 'Jugar')..rutaAudioLocal = '/voz.m4a',
        picture(8, 'Escuela'),
      ]);
      expect(day.available, isTrue);
      final first = day.finish();
      await pumpEventQueue();
      expect(speech.spoken, ['Terminé. Ahora, Escuela']);
      speech.completions.last.complete();
      await first;
      now = now.add(const Duration(seconds: 5));
      day.finish();
      await pumpEventQueue();
      expect(speech.spoken.last, 'Terminé. Ahora,');
      speech.completions.last.complete();
      await pumpEventQueue();
      expect(speech.spoken.last, '▶ /voz.m4a');
      speech.completions.last.complete();
      await pumpEventQueue();
      now = now.add(const Duration(seconds: 5));
      day.finish();
      await pumpEventQueue();
      expect(speech.spoken.last, 'Terminé.');
      expect(day.day.current, isNull);
      // Lo hecho sigue ahí al volver a abrir.
      await store.flush();
      final again = create();
      await again.load(const []);
      expect(again.day.current, isNull);
      expect(again.day.canUndo, isTrue);
    });

    test('un toque repetido no salta actividades', () async {
      final day = create();
      await day.load(const []);
      day.finish();
      now = now.add(const Duration(milliseconds: 400));
      day.finish();
      await pumpEventQueue();
      expect(day.day.current!.step.text, 'Escuela');
      expect(speech.spoken, hasLength(1));
      now = now.add(const Duration(seconds: 2));
      day.finish();
      expect(day.day.current!.step.text, 'Jugar');
      // Después de deshacer se puede volver a terminar enseguida.
      day.undo();
      expect(day.day.current!.step.text, 'Escuela');
      day.finish();
      expect(day.day.current!.step.text, 'Jugar');
    });

    test('tocar una actividad la dice; si hoy no toca, también', () async {
      final day = create();
      await day.load(const []);
      day.say(day.day.current!);
      await pumpEventQueue();
      expect(speech.spoken.last, 'Desayunar');
      day.say(DayEntry(day.day.entries[1].step, DayStatus.skipped, false));
      await pumpEventQueue();
      expect(speech.spoken.last, 'Hoy no. Escuela');
      expect(day.day.canUndo, isFalse);
    });

    test('a medianoche empieza el día siguiente', () async {
      final day = create();
      await day.load(const []);
      day.finish();
      var changes = 0;
      day.addListener(() => changes++);
      day.refresh();
      expect(changes, 0);
      now = tomorrow;
      day.refresh();
      expect(changes, 1);
      expect(day.day.current!.step.text, 'Desayunar');
      expect(day.day.canUndo, isFalse);
    });

    test('si algo falla, el comunicador sigue y se avisa', () async {
      final broken = FailingDayStore()..failLoad = true;
      final day = create(broken);
      await day.load(const []);
      expect(day.available, isFalse);
      expect(day.error, isNull);
      broken.failLoad = false;
      await day.load(const []);
      day.finish();
      await pumpEventQueue();
      expect(day.day.current!.step.text, 'Dos');
      expect(day.error, contains('No se pudo guardar'));
    });
  });
}
