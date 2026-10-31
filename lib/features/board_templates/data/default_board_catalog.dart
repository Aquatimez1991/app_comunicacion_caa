import '../domain/board_template.dart';

// Plantillas editables de producto. La selección final se acuerda con cada usuario.
abstract final class DefaultBoardCatalog {
  static const _person = '#FFF3B0';
  static const _verb = '#B0F2B6';
  static const _noun = '#FFD1A9';
  static const _description = '#A9DDF9';

  static const core = [
    TemplateWord('Yo', color: _person),
    TemplateWord('Tú', color: _person),
    TemplateWord('Quiero', search: 'querer', color: _verb),
    TemplateWord('No quiero', search: 'rechazar', color: _verb),
    TemplateWord('Sí'),
    TemplateWord('No'),
    TemplateWord('Más'),
    TemplateWord('Otro', search: 'otro'),
    TemplateWord('Ayuda', search: 'ayudar'),
    TemplateWord('Parar', color: _verb),
    TemplateWord('Descansar', color: _verb),
    TemplateWord('Terminé', search: 'terminar', color: _verb),
    TemplateWord('Me gusta', search: 'gustar', color: _verb),
    TemplateWord('No me gusta', search: 'no gustar', color: _verb),
    TemplateWord('Comer', color: _verb),
    TemplateWord('Beber', color: _verb),
    TemplateWord('Ir', color: _verb),
    TemplateWord('Jugar', color: _verb),
    TemplateWord('Ver', color: _verb),
    TemplateWord('Dar', color: _verb),
    TemplateWord('Abrir', color: _verb),
    TemplateWord('Cerrar', color: _verb),
    TemplateWord('Dónde', search: 'dónde'),
    TemplateWord('Qué', search: 'qué'),
    TemplateWord('Agua', color: _noun),
    TemplateWord('Baño', search: 'inodoro', color: _noun),
    TemplateWord('Me duele', search: 'dolor'),
    TemplateWord('No entiendo', search: 'no entender'),
  ];

  static const needs = TemplateCategory('Necesidades', [
    TemplateWord('Tengo hambre', search: 'hambre'),
    TemplateWord('Tengo sed', search: 'sed'),
    TemplateWord('Tengo sueño', search: 'sueño'),
    TemplateWord('Tengo frío', search: 'frío'),
    TemplateWord('Tengo calor', search: 'calor'),
    TemplateWord('Menos ruido', search: 'silencio'),
    TemplateWord('Estar solo', search: 'solo'),
    TemplateWord('Acompáñame', search: 'acompañar'),
  ], search: 'necesitar');

  static const social = TemplateCategory('Conversación', [
    TemplateWord('Hola'),
    TemplateWord('Adiós'),
    TemplateWord('Gracias'),
    TemplateWord('Por favor'),
    TemplateWord('Perdón'),
    TemplateWord('Mi turno', search: 'turno'),
    TemplateWord('Espera', search: 'esperar'),
    TemplateWord('Otra vez', search: 'repetir'),
  ], search: 'hablar');

  static const food = TemplateCategory('Comida y bebida', [
    TemplateWord('Pan', color: _noun),
    TemplateWord('Arroz', color: _noun),
    TemplateWord('Pollo', color: _noun),
    TemplateWord('Sopa', color: _noun),
    TemplateWord('Manzana', color: _noun),
    TemplateWord('Plátano', color: _noun),
    TemplateWord('Leche', color: _noun),
    TemplateWord('Jugo', search: 'zumo', color: _noun),
    TemplateWord('Galleta', color: _noun),
    TemplateWord('Yogur', color: _noun),
  ], search: 'alimentos');

  static const people = TemplateCategory('Personas', [
    TemplateWord('Mamá', color: _person),
    TemplateWord('Papá', color: _person),
    TemplateWord('Hermano', color: _person),
    TemplateWord('Hermana', color: _person),
    TemplateWord('Abuela', color: _person),
    TemplateWord('Abuelo', color: _person),
    TemplateWord('Amigo', color: _person),
    TemplateWord('Profesora', color: _person),
  ]);

  static const feelings = TemplateCategory('Cómo me siento', [
    TemplateWord('Contento', color: _description),
    TemplateWord('Triste', color: _description),
    TemplateWord('Enfadado', color: _description),
    TemplateWord('Tengo miedo', search: 'miedo'),
    TemplateWord('Cansado', color: _description),
    TemplateWord('Tranquilo', color: _description),
    TemplateWord('Nervioso', color: _description),
    TemplateWord('Estoy bien', search: 'bien'),
  ], search: 'emociones');

  static const body = TemplateCategory('Cuerpo', [
    TemplateWord('Cabeza', color: _noun),
    TemplateWord('Barriga', color: _noun),
    TemplateWord('Boca', color: _noun),
    TemplateWord('Diente', color: _noun),
    TemplateWord('Oído', color: _noun),
    TemplateWord('Garganta', color: _noun),
    TemplateWord('Mano', color: _noun),
    TemplateWord('Pie', color: _noun),
  ]);

  static const hygiene = TemplateCategory('Higiene', [
    TemplateWord('Lavarse las manos', search: 'lavar manos', color: _verb),
    TemplateWord(
      'Cepillarse los dientes',
      search: 'lavar dientes',
      color: _verb,
    ),
    TemplateWord('Ducharse', color: _verb),
    TemplateWord('Vestirse', search: 'vestir', color: _verb),
    TemplateWord('Papel higiénico', color: _noun),
    TemplateWord('Jabón', color: _noun),
    TemplateWord('Toalla', color: _noun),
    TemplateWord('Ropa', color: _noun),
  ]);

  static const places = TemplateCategory('Lugares', [
    TemplateWord('Casa', color: _noun),
    TemplateWord('Escuela', color: _noun),
    TemplateWord('Parque', color: _noun),
    TemplateWord('Habitación', color: _noun),
    TemplateWord('Cocina', color: _noun),
    TemplateWord('Tienda', color: _noun),
    TemplateWord('Hospital', color: _noun),
    TemplateWord('Calle', color: _noun),
  ]);

  static const play = TemplateCategory('Actividades', [
    TemplateWord('Pelota', color: _noun),
    TemplateWord('Música', color: _noun),
    TemplateWord('Libro', color: _noun),
    TemplateWord('Dibujar', color: _verb),
    TemplateWord('Pasear', color: _verb),
    TemplateWord('Columpio', color: _noun),
    TemplateWord('Bailar', color: _verb),
    TemplateWord('Construir', color: _verb),
  ], search: 'jugar');

  static const actions = TemplateCategory('Acciones', [
    TemplateWord('Ven', search: 'venir', color: _verb),
    TemplateWord('Escuchar', color: _verb),
    TemplateWord('Buscar', color: _verb),
    TemplateWord('Sentarse', color: _verb),
    TemplateWord('Dormir', color: _verb),
    TemplateWord('Esperar', color: _verb),
    TemplateWord('Cambiar', color: _verb),
    TemplateWord('Elegir', color: _verb),
  ]);

  static const questions = TemplateCategory('Preguntas', [
    TemplateWord('Quién'),
    TemplateWord('Cuándo'),
    TemplateWord('Por qué'),
    TemplateWord('Cómo'),
    TemplateWord('Cuál'),
    TemplateWord('Cuánto'),
  ], search: 'preguntar');

  static const time = TemplateCategory('Tiempo y lugar', [
    TemplateWord('Ahora'),
    TemplateWord('Después'),
    TemplateWord('Hoy'),
    TemplateWord('Mañana'),
    TemplateWord('Aquí'),
    TemplateWord('Allí'),
    TemplateWord('Dentro'),
    TemplateWord('Fuera'),
  ], search: 'tiempo');

  static const descriptions = TemplateCategory('Describir', [
    TemplateWord('Grande', color: _description),
    TemplateWord('Pequeño', color: _description),
    TemplateWord('Bueno', color: _description),
    TemplateWord('Malo', color: _description),
    TemplateWord('Rápido', color: _description),
    TemplateWord('Despacio', color: _description),
    TemplateWord('Mío', color: _description),
    TemplateWord('Tuyo', color: _description),
  ], search: 'diferente');

  static const objects = TemplateCategory('Objetos', [
    TemplateWord('Vaso', color: _noun),
    TemplateWord('Plato', color: _noun),
    TemplateWord('Cuchara', color: _noun),
    TemplateWord('Tenedor', color: _noun),
    TemplateWord('Mesa', color: _noun),
    TemplateWord('Silla', color: _noun),
    TemplateWord('Teléfono', color: _noun),
    TemplateWord('Mochila', color: _noun),
  ]);
  static const transport = TemplateCategory('Transporte', [
    TemplateWord('Carro', search: 'coche', color: _noun),
    TemplateWord('Autobús', color: _noun),
    TemplateWord('Bicicleta', color: _noun),
    TemplateWord('Taxi', color: _noun),
    TemplateWord('Tren', color: _noun),
    TemplateWord('Avión', color: _noun),
  ]);
  static const animals = TemplateCategory('Animales', [
    TemplateWord('Perro', color: _noun),
    TemplateWord('Gato', color: _noun),
    TemplateWord('Pájaro', color: _noun),
    TemplateWord('Pez', color: _noun),
  ]);

  static const essential = BoardTemplate(
    id: 'essential-v1',
    title: 'Inicio esencial',
    description:
        'Palabras de uso frecuente, necesidades, conversación y comida. Editable desde el primer momento.',
    core: core,
    categories: [needs, social, food],
  );
  static const everyday = BoardTemplate(
    id: 'everyday-v1',
    title: 'Vida cotidiana',
    description:
        'El mismo núcleo y categorías para personas, sentimientos, cuerpo, higiene, lugares, objetos, transporte, animales, actividades, acciones, preguntas, tiempo y descripción.',
    core: core,
    categories: [
      needs,
      social,
      food,
      people,
      feelings,
      body,
      hygiene,
      places,
      play,
      actions,
      questions,
      time,
      descriptions,
      objects,
      transport,
      animals,
    ],
  );
  static const all = [essential, everyday];
}
