// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pictograma.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetPictogramaCollection on Isar {
  IsarCollection<Pictograma> get pictogramas => this.collection();
}

const PictogramaSchema = CollectionSchema(
  name: r'Pictograma',
  id: 714786452125882663,
  properties: {
    r'colorFondoHex': PropertySchema(
      id: 0,
      name: r'colorFondoHex',
      type: IsarType.string,
    ),
    r'posicionIndice': PropertySchema(
      id: 1,
      name: r'posicionIndice',
      type: IsarType.long,
    ),
    r'rutaAudioLocal': PropertySchema(
      id: 2,
      name: r'rutaAudioLocal',
      type: IsarType.string,
    ),
    r'rutaImagenLocal': PropertySchema(
      id: 3,
      name: r'rutaImagenLocal',
      type: IsarType.string,
    ),
    r'texto': PropertySchema(
      id: 4,
      name: r'texto',
      type: IsarType.string,
    )
  },
  estimateSize: _pictogramaEstimateSize,
  serialize: _pictogramaSerialize,
  deserialize: _pictogramaDeserialize,
  deserializeProp: _pictogramaDeserializeProp,
  idName: r'id',
  indexes: {},
  links: {
    r'tableroPadre': LinkSchema(
      id: -7602999771277638939,
      name: r'tableroPadre',
      target: r'Tablero',
      single: true,
    ),
    r'abreTableroDestino': LinkSchema(
      id: -2899331157176727242,
      name: r'abreTableroDestino',
      target: r'Tablero',
      single: true,
    )
  },
  embeddedSchemas: {},
  getId: _pictogramaGetId,
  getLinks: _pictogramaGetLinks,
  attach: _pictogramaAttach,
  version: '3.1.0+1',
);

int _pictogramaEstimateSize(
  Pictograma object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  {
    final value = object.colorFondoHex;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  bytesCount += 3 + object.rutaAudioLocal.length * 3;
  bytesCount += 3 + object.rutaImagenLocal.length * 3;
  bytesCount += 3 + object.texto.length * 3;
  return bytesCount;
}

void _pictogramaSerialize(
  Pictograma object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeString(offsets[0], object.colorFondoHex);
  writer.writeLong(offsets[1], object.posicionIndice);
  writer.writeString(offsets[2], object.rutaAudioLocal);
  writer.writeString(offsets[3], object.rutaImagenLocal);
  writer.writeString(offsets[4], object.texto);
}

Pictograma _pictogramaDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = Pictograma();
  object.colorFondoHex = reader.readStringOrNull(offsets[0]);
  object.id = id;
  object.posicionIndice = reader.readLong(offsets[1]);
  object.rutaAudioLocal = reader.readString(offsets[2]);
  object.rutaImagenLocal = reader.readString(offsets[3]);
  object.texto = reader.readString(offsets[4]);
  return object;
}

P _pictogramaDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readStringOrNull(offset)) as P;
    case 1:
      return (reader.readLong(offset)) as P;
    case 2:
      return (reader.readString(offset)) as P;
    case 3:
      return (reader.readString(offset)) as P;
    case 4:
      return (reader.readString(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

Id _pictogramaGetId(Pictograma object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _pictogramaGetLinks(Pictograma object) {
  return [object.tableroPadre, object.abreTableroDestino];
}

void _pictogramaAttach(IsarCollection<dynamic> col, Id id, Pictograma object) {
  object.id = id;
  object.tableroPadre
      .attach(col, col.isar.collection<Tablero>(), r'tableroPadre', id);
  object.abreTableroDestino
      .attach(col, col.isar.collection<Tablero>(), r'abreTableroDestino', id);
}

extension PictogramaQueryWhereSort
    on QueryBuilder<Pictograma, Pictograma, QWhere> {
  QueryBuilder<Pictograma, Pictograma, QAfterWhere> anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }
}

extension PictogramaQueryWhere
    on QueryBuilder<Pictograma, Pictograma, QWhereClause> {
  QueryBuilder<Pictograma, Pictograma, QAfterWhereClause> idEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(
        lower: id,
        upper: id,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterWhereClause> idNotEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IdWhereClause.lessThan(upper: id, includeUpper: false),
            )
            .addWhereClause(
              IdWhereClause.greaterThan(lower: id, includeLower: false),
            );
      } else {
        return query
            .addWhereClause(
              IdWhereClause.greaterThan(lower: id, includeLower: false),
            )
            .addWhereClause(
              IdWhereClause.lessThan(upper: id, includeUpper: false),
            );
      }
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterWhereClause> idGreaterThan(Id id,
      {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.greaterThan(lower: id, includeLower: include),
      );
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterWhereClause> idLessThan(Id id,
      {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.lessThan(upper: id, includeUpper: include),
      );
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterWhereClause> idBetween(
    Id lowerId,
    Id upperId, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(
        lower: lowerId,
        includeLower: includeLower,
        upper: upperId,
        includeUpper: includeUpper,
      ));
    });
  }
}

extension PictogramaQueryFilter
    on QueryBuilder<Pictograma, Pictograma, QFilterCondition> {
  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      colorFondoHexIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'colorFondoHex',
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      colorFondoHexIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'colorFondoHex',
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      colorFondoHexEqualTo(
    String? value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'colorFondoHex',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      colorFondoHexGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'colorFondoHex',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      colorFondoHexLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'colorFondoHex',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      colorFondoHexBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'colorFondoHex',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      colorFondoHexStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'colorFondoHex',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      colorFondoHexEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'colorFondoHex',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      colorFondoHexContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'colorFondoHex',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      colorFondoHexMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'colorFondoHex',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      colorFondoHexIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'colorFondoHex',
        value: '',
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      colorFondoHexIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'colorFondoHex',
        value: '',
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition> idEqualTo(
      Id value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition> idGreaterThan(
    Id value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition> idLessThan(
    Id value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition> idBetween(
    Id lower,
    Id upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'id',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      posicionIndiceEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'posicionIndice',
        value: value,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      posicionIndiceGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'posicionIndice',
        value: value,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      posicionIndiceLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'posicionIndice',
        value: value,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      posicionIndiceBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'posicionIndice',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      rutaAudioLocalEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'rutaAudioLocal',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      rutaAudioLocalGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'rutaAudioLocal',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      rutaAudioLocalLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'rutaAudioLocal',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      rutaAudioLocalBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'rutaAudioLocal',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      rutaAudioLocalStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'rutaAudioLocal',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      rutaAudioLocalEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'rutaAudioLocal',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      rutaAudioLocalContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'rutaAudioLocal',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      rutaAudioLocalMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'rutaAudioLocal',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      rutaAudioLocalIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'rutaAudioLocal',
        value: '',
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      rutaAudioLocalIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'rutaAudioLocal',
        value: '',
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      rutaImagenLocalEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'rutaImagenLocal',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      rutaImagenLocalGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'rutaImagenLocal',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      rutaImagenLocalLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'rutaImagenLocal',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      rutaImagenLocalBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'rutaImagenLocal',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      rutaImagenLocalStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'rutaImagenLocal',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      rutaImagenLocalEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'rutaImagenLocal',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      rutaImagenLocalContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'rutaImagenLocal',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      rutaImagenLocalMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'rutaImagenLocal',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      rutaImagenLocalIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'rutaImagenLocal',
        value: '',
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      rutaImagenLocalIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'rutaImagenLocal',
        value: '',
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition> textoEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'texto',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition> textoGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'texto',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition> textoLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'texto',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition> textoBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'texto',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition> textoStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'texto',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition> textoEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'texto',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition> textoContains(
      String value,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'texto',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition> textoMatches(
      String pattern,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'texto',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition> textoIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'texto',
        value: '',
      ));
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      textoIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'texto',
        value: '',
      ));
    });
  }
}

extension PictogramaQueryObject
    on QueryBuilder<Pictograma, Pictograma, QFilterCondition> {}

extension PictogramaQueryLinks
    on QueryBuilder<Pictograma, Pictograma, QFilterCondition> {
  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition> tableroPadre(
      FilterQuery<Tablero> q) {
    return QueryBuilder.apply(this, (query) {
      return query.link(q, r'tableroPadre');
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      tableroPadreIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.linkLength(r'tableroPadre', 0, true, 0, true);
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      abreTableroDestino(FilterQuery<Tablero> q) {
    return QueryBuilder.apply(this, (query) {
      return query.link(q, r'abreTableroDestino');
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterFilterCondition>
      abreTableroDestinoIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.linkLength(r'abreTableroDestino', 0, true, 0, true);
    });
  }
}

extension PictogramaQuerySortBy
    on QueryBuilder<Pictograma, Pictograma, QSortBy> {
  QueryBuilder<Pictograma, Pictograma, QAfterSortBy> sortByColorFondoHex() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'colorFondoHex', Sort.asc);
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterSortBy> sortByColorFondoHexDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'colorFondoHex', Sort.desc);
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterSortBy> sortByPosicionIndice() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'posicionIndice', Sort.asc);
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterSortBy>
      sortByPosicionIndiceDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'posicionIndice', Sort.desc);
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterSortBy> sortByRutaAudioLocal() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rutaAudioLocal', Sort.asc);
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterSortBy>
      sortByRutaAudioLocalDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rutaAudioLocal', Sort.desc);
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterSortBy> sortByRutaImagenLocal() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rutaImagenLocal', Sort.asc);
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterSortBy>
      sortByRutaImagenLocalDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rutaImagenLocal', Sort.desc);
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterSortBy> sortByTexto() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'texto', Sort.asc);
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterSortBy> sortByTextoDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'texto', Sort.desc);
    });
  }
}

extension PictogramaQuerySortThenBy
    on QueryBuilder<Pictograma, Pictograma, QSortThenBy> {
  QueryBuilder<Pictograma, Pictograma, QAfterSortBy> thenByColorFondoHex() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'colorFondoHex', Sort.asc);
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterSortBy> thenByColorFondoHexDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'colorFondoHex', Sort.desc);
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterSortBy> thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterSortBy> thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterSortBy> thenByPosicionIndice() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'posicionIndice', Sort.asc);
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterSortBy>
      thenByPosicionIndiceDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'posicionIndice', Sort.desc);
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterSortBy> thenByRutaAudioLocal() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rutaAudioLocal', Sort.asc);
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterSortBy>
      thenByRutaAudioLocalDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rutaAudioLocal', Sort.desc);
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterSortBy> thenByRutaImagenLocal() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rutaImagenLocal', Sort.asc);
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterSortBy>
      thenByRutaImagenLocalDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rutaImagenLocal', Sort.desc);
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterSortBy> thenByTexto() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'texto', Sort.asc);
    });
  }

  QueryBuilder<Pictograma, Pictograma, QAfterSortBy> thenByTextoDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'texto', Sort.desc);
    });
  }
}

extension PictogramaQueryWhereDistinct
    on QueryBuilder<Pictograma, Pictograma, QDistinct> {
  QueryBuilder<Pictograma, Pictograma, QDistinct> distinctByColorFondoHex(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'colorFondoHex',
          caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<Pictograma, Pictograma, QDistinct> distinctByPosicionIndice() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'posicionIndice');
    });
  }

  QueryBuilder<Pictograma, Pictograma, QDistinct> distinctByRutaAudioLocal(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'rutaAudioLocal',
          caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<Pictograma, Pictograma, QDistinct> distinctByRutaImagenLocal(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'rutaImagenLocal',
          caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<Pictograma, Pictograma, QDistinct> distinctByTexto(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'texto', caseSensitive: caseSensitive);
    });
  }
}

extension PictogramaQueryProperty
    on QueryBuilder<Pictograma, Pictograma, QQueryProperty> {
  QueryBuilder<Pictograma, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<Pictograma, String?, QQueryOperations> colorFondoHexProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'colorFondoHex');
    });
  }

  QueryBuilder<Pictograma, int, QQueryOperations> posicionIndiceProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'posicionIndice');
    });
  }

  QueryBuilder<Pictograma, String, QQueryOperations> rutaAudioLocalProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'rutaAudioLocal');
    });
  }

  QueryBuilder<Pictograma, String, QQueryOperations> rutaImagenLocalProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'rutaImagenLocal');
    });
  }

  QueryBuilder<Pictograma, String, QQueryOperations> textoProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'texto');
    });
  }
}
