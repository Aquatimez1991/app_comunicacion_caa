/// Actividad de un día.
class DayStep {
  final int id;
  final String text;

  /// Pictograma del tablero, para usar siempre su imagen y su voz actuales.
  final int? picture;

  /// Símbolo incluido en la aplicación, por si no está en el tablero.
  final String? symbol;
  const DayStep({this.id = 0, required this.text, this.picture, this.symbol});

  DayStep _withId(int id) =>
      DayStep(id: id, text: text, picture: picture, symbol: symbol);

  Map<String, dynamic> _toJson(Object? Function(int) reference) => {
    'id': id,
    'text': text,
    'picture': picture == null ? null : reference(picture!),
    'symbol': symbol,
  };
  factory DayStep._fromJson(Map json, int? Function(Object) picture) => DayStep(
    id: json['id'] as int,
    text: json['text'] as String,
    picture: switch (json['picture']) {
      null => null,
      final Object reference => picture(reference),
    },
    symbol: json['symbol'] as String?,
  );
}

/// Un tipo de día: de colegio, fin de semana…
class DayPlan {
  final int id;
  final String name;

  /// De 1, lunes, a 7, domingo.
  final Set<int> weekdays;
  final List<DayStep> steps;
  const DayPlan({
    this.id = 0,
    required this.name,
    this.weekdays = const {},
    this.steps = const [],
  });
  DayPlan copyWith({
    int? id,
    String? name,
    Set<int>? weekdays,
    List<DayStep>? steps,
  }) => DayPlan(
    id: id ?? this.id,
    name: name ?? this.name,
    weekdays: weekdays ?? this.weekdays,
    steps: steps ?? this.steps,
  );
}

/// Lo que ha pasado o ha cambiado en una fecha. Al día siguiente se descarta:
/// no hay historial.
class _Today {
  final String date;

  /// Actividades terminadas, en el orden en que se terminaron.
  final List<int> done;
  final Set<int> skipped, added;

  /// Actividades de hoy si un adulto las cambió; nulo son las de siempre.
  final List<DayStep>? steps;
  const _Today(
    this.date, {
    this.done = const [],
    this.skipped = const {},
    this.added = const {},
    this.steps,
  });
  _Today copyWith({
    List<int>? done,
    Set<int>? skipped,
    Set<int>? added,
    List<DayStep>? steps,
  }) => _Today(
    date,
    done: done ?? this.done,
    skipped: skipped ?? this.skipped,
    added: added ?? this.added,
    steps: steps ?? this.steps,
  );
}

enum DayStatus { done, skipped, pending }

class DayEntry {
  final DayStep step;
  final DayStatus status;

  /// No es lo habitual: se añadió solo para hoy.
  final bool added;
  const DayEntry(this.step, this.status, this.added);
}

/// Un día concreto, listo para mostrarse.
class Day {
  final DayPlan? plan;
  final List<DayEntry> entries;

  /// Un adulto cambió algo respecto al día de siempre.
  final bool changed;
  const Day(this.plan, this.entries, this.changed);

  /// Posición de lo que toca ahora, o -1 si ya no queda nada.
  int get now => entries.indexWhere((e) => e.status == DayStatus.pending);
  int get next =>
      entries.indexWhere((e) => e.status == DayStatus.pending, now + 1);
  DayEntry? get current => now < 0 ? null : entries[now];
  DayEntry? get following => now < 0 || next < 0 ? null : entries[next];
  bool get canUndo => entries.any((e) => e.status == DayStatus.done);

  /// Lo que hoy no toca y todavía se podría estar esperando.
  Iterable<DayEntry> get cancelled => entries
      .skip(entries.lastIndexWhere((e) => e.status == DayStatus.done) + 1)
      .where((e) => e.status == DayStatus.skipped);
}

/// Los días preparados para un perfil. Es inmutable: cada cambio devuelve
/// otra agenda.
class DayAgenda {
  final List<DayPlan> plans;

  /// Se ve el día entero, o solo lo de ahora y lo de después.
  final bool wholeDay;
  final int _nextId;
  final _Today? _today;
  const DayAgenda({this.plans = const [], this.wholeDay = false})
    : _nextId = 1,
      _today = null;
  const DayAgenda._(this.plans, this.wholeDay, this._nextId, this._today);

  DayAgenda _with({
    List<DayPlan>? plans,
    bool? wholeDay,
    int? nextId,
    _Today? today,
  }) => DayAgenda._(
    plans ?? this.plans,
    wholeDay ?? this.wholeDay,
    nextId ?? _nextId,
    today ?? _today,
  );

  /// Hay algo que enseñar, hoy u otro día.
  bool isUsed(DateTime date) =>
      plans.any((p) => p.steps.isNotEmpty) || _stepsOn(date).isNotEmpty;

  static String _key(DateTime date) => '${date.year}-${date.month}-${date.day}';
  _Today _on(DateTime date) =>
      _today?.date == _key(date) ? _today! : _Today(_key(date));
  DayPlan? _planOn(DateTime date) =>
      plans.where((p) => p.weekdays.contains(date.weekday)).firstOrNull;
  List<DayStep> _stepsOn(DateTime date) =>
      _on(date).steps ?? _planOn(date)?.steps ?? const [];

  Day day(DateTime date) {
    final today = _on(date);
    return Day(_planOn(date), [
      for (final step in _stepsOn(date))
        DayEntry(
          step,
          today.skipped.contains(step.id)
              ? DayStatus.skipped
              : today.done.contains(step.id)
              ? DayStatus.done
              : DayStatus.pending,
          today.added.contains(step.id),
        ),
    ], today.steps != null || today.skipped.isNotEmpty);
  }

  // --- Lo que hace el niño

  /// Termina lo que toca ahora.
  DayAgenda finish(DateTime date) {
    final current = day(date).current;
    if (current == null) return this;
    final today = _on(date);
    return _with(today: today.copyWith(done: [...today.done, current.step.id]));
  }

  /// Vuelve a lo último que se terminó.
  DayAgenda undo(DateTime date) {
    final today = _on(date), shown = day(date).entries;
    final last = today.done.lastIndexWhere(
      (id) => shown.any((e) => e.step.id == id && e.status == DayStatus.done),
    );
    if (last < 0) return this;
    return _with(today: today.copyWith(done: [...today.done]..removeAt(last)));
  }

  // --- Cambios de hoy

  /// Lo que toca ahora es [id]: lo anterior queda hecho y lo demás, pendiente.
  DayAgenda goTo(DateTime date, int id) {
    final before = _stepsOn(date).takeWhile((s) => s.id != id);
    final today = _on(date);
    return _with(
      today: today.copyWith(
        done: [for (final step in before) step.id],
        skipped: {...today.skipped}..remove(id),
      ),
    );
  }

  /// «Hoy no», o volver a contar con ello.
  DayAgenda toggleSkipped(DateTime date, int id) {
    final today = _on(date), skipped = {...today.skipped};
    if (!skipped.remove(id)) skipped.add(id);
    return _with(
      today: today.copyWith(
        skipped: skipped,
        done: [...today.done]..remove(id),
      ),
    );
  }

  /// Añade [steps] solo para hoy, justo después de lo que toca ahora.
  DayAgenda addToday(DateTime date, List<DayStep> steps) {
    final today = _on(date), list = [..._stepsOn(date)], now = day(date).now;
    final (fresh, nextId) = _numbered(steps);
    list.insertAll(now < 0 ? list.length : now + 1, fresh);
    return _with(
      nextId: nextId,
      today: today.copyWith(
        steps: list,
        added: {...today.added, for (final step in fresh) step.id},
      ),
    );
  }

  DayAgenda moveToday(DateTime date, int index, int delta) => _with(
    today: _on(date).copyWith(steps: moved(_stepsOn(date), index, delta)),
  );

  DayAgenda removeToday(DateTime date, int id) => _with(
    today: _on(date).copyWith(
      steps: [
        for (final step in _stepsOn(date))
          if (step.id != id) step,
      ],
    ),
  );

  /// Quita los cambios de hoy y conserva lo que ya se terminó.
  DayAgenda restoreToday(DateTime date) =>
      _with(today: _Today(_key(date), done: _on(date).done));

  // --- Los días de siempre

  (List<DayStep>, int) _numbered(List<DayStep> steps) => (
    [for (final (i, step) in steps.indexed) step._withId(_nextId + i)],
    _nextId + steps.length,
  );

  DayAgenda addPlan(DayPlan plan) {
    final (steps, nextId) = _numbered(plan.steps);
    final taken = {for (final p in plans) ...p.weekdays};
    return _with(
      nextId: nextId + 1,
      plans: [
        ...plans,
        plan.copyWith(
          id: nextId,
          steps: steps,
          weekdays: plan.weekdays.difference(taken),
        ),
      ],
    );
  }

  DayAgenda removePlan(int id) => _with(
    plans: [
      for (final plan in plans)
        if (plan.id != id) plan,
    ],
  );

  DayAgenda _edit(int id, DayPlan Function(DayPlan) change) => _with(
    plans: [for (final plan in plans) plan.id == id ? change(plan) : plan],
  );

  DayAgenda renamePlan(int id, String name) =>
      _edit(id, (p) => p.copyWith(name: name));

  /// Cada día de la semana tiene un solo plan: al elegirlo aquí, se quita de
  /// donde estuviera.
  DayAgenda toggleWeekday(int id, int weekday) => _with(
    plans: [
      for (final plan in plans)
        plan.copyWith(
          weekdays: plan.id == id && !plan.weekdays.contains(weekday)
              ? {...plan.weekdays, weekday}
              : plan.weekdays.difference({weekday}),
        ),
    ],
  );

  DayAgenda addSteps(int id, List<DayStep> steps) {
    final (fresh, nextId) = _numbered(steps);
    return _edit(
      id,
      (p) => p.copyWith(steps: [...p.steps, ...fresh]),
    )._with(nextId: nextId);
  }

  DayAgenda moveStep(int id, int index, int delta) =>
      _edit(id, (p) => p.copyWith(steps: moved(p.steps, index, delta)));

  DayAgenda removeStep(int id, int step) => _edit(
    id,
    (p) => p.copyWith(
      steps: [
        for (final s in p.steps)
          if (s.id != step) s,
      ],
    ),
  );

  DayAgenda show({required bool wholeDay}) => _with(wholeDay: wholeDay);

  static List<DayStep> moved(List<DayStep> steps, int index, int delta) {
    final target = index + delta;
    if (target < 0 || target >= steps.length) return steps;
    final list = [...steps];
    list.insert(target, list.removeAt(index));
    return list;
  }

  // --- Pictogramas del tablero

  bool uses(int picture) => [
    for (final plan in plans) ...plan.steps,
    ...?_today?.steps,
  ].any((s) => s.picture == picture);

  /// El pictograma se va a borrar. La actividad conserva su nombre, y nunca
  /// señala a otro que reutilice el mismo número.
  DayAgenda detach(int picture, String text) {
    List<DayStep> change(List<DayStep> steps) => [
      for (final s in steps)
        s.picture == picture
            ? DayStep(id: s.id, text: text, symbol: s.symbol)
            : s,
    ];
    final steps = _today?.steps;
    return _with(
      plans: [for (final p in plans) p.copyWith(steps: change(p.steps))],
      today: steps == null ? null : _today!.copyWith(steps: change(steps)),
    );
  }

  // --- Archivo

  Map<String, dynamic> _toJson(Object? Function(int) reference) => {
    'version': 1,
    'wholeDay': wholeDay,
    'nextId': _nextId,
    'plans': [
      for (final plan in plans)
        {
          'id': plan.id,
          'name': plan.name,
          'weekdays': plan.weekdays.toList()..sort(),
          'steps': [for (final s in plan.steps) s._toJson(reference)],
        },
    ],
  };

  Map<String, dynamic> toJson() => {
    ..._toJson((id) => id),
    if (_today case final today?)
      'today': {
        'date': today.date,
        'done': today.done,
        'skipped': today.skipped.toList(),
        'added': today.added.toList(),
        'steps': today.steps?.map((s) => s._toJson((id) => id)).toList(),
      },
  };

  /// Para la copia de seguridad: sin lo de hoy, y con cada pictograma como lo
  /// nombre [reference], porque su número cambia al restaurar.
  Map<String, dynamic> export(Object? Function(int picture) reference) =>
      _toJson(reference);

  factory DayAgenda.fromJson(
    Map json, {
    int? Function(Object reference)? picture,
  }) {
    final resolve = picture ?? (Object reference) => reference as int;
    List<DayStep> steps(Object? list) => [
      for (final step in (list as List).cast<Map>())
        DayStep._fromJson(step, resolve),
    ];
    final today = json['today'] as Map?;
    return DayAgenda._(
      [
        for (final plan in (json['plans'] as List).cast<Map>())
          DayPlan(
            id: plan['id'] as int,
            name: plan['name'] as String,
            weekdays: (plan['weekdays'] as List).cast<int>().toSet(),
            steps: steps(plan['steps']),
          ),
      ],
      json['wholeDay'] as bool,
      json['nextId'] as int,
      today == null
          ? null
          : _Today(
              today['date'] as String,
              done: (today['done'] as List).cast<int>().toList(),
              skipped: (today['skipped'] as List).cast<int>().toSet(),
              added: (today['added'] as List).cast<int>().toSet(),
              steps: today['steps'] == null ? null : steps(today['steps']),
            ),
    );
  }
}
