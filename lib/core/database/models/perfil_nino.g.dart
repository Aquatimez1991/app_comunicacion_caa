// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'perfil_nino.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetPerfilNinoCollection on Isar {
  IsarCollection<PerfilNino> get perfilNinos => this.collection();
}

const PerfilNinoSchema = CollectionSchema(
  name: r'PerfilNino',
  id: 2252204610254979311,
  properties: {
    r'actividadFavorita': PropertySchema(
      id: 0,
      name: r'actividadFavorita',
      type: IsarType.string,
    ),
    r'avatarHexColor': PropertySchema(
      id: 1,
      name: r'avatarHexColor',
      type: IsarType.string,
    ),
    r'comidaFavorita': PropertySchema(
      id: 2,
      name: r'comidaFavorita',
      type: IsarType.string,
    ),
    r'nombre': PropertySchema(
      id: 3,
      name: r'nombre',
      type: IsarType.string,
    ),
    r'tableroPrincipalId': PropertySchema(
      id: 4,
      name: r'tableroPrincipalId',
      type: IsarType.long,
    ),
    r'vozFemenina': PropertySchema(
      id: 5,
      name: r'vozFemenina',
      type: IsarType.bool,
    )
  },
  estimateSize: _perfilNinoEstimateSize,
  serialize: _perfilNinoSerialize,
  deserialize: _perfilNinoDeserialize,
  deserializeProp: _perfilNinoDeserializeProp,
  idName: r'id',
  indexes: {},
  links: {},
  embeddedSchemas: {},
  getId: _perfilNinoGetId,
  getLinks: _perfilNinoGetLinks,
  attach: _perfilNinoAttach,
  version: '3.1.0+1',
);

int _perfilNinoEstimateSize(
  PerfilNino object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  {
    final value = object.actividadFavorita;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  bytesCount += 3 + object.avatarHexColor.length * 3;
  {
    final value = object.comidaFavorita;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  bytesCount += 3 + object.nombre.length * 3;
  return bytesCount;
}

void _perfilNinoSerialize(
  PerfilNino object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeString(offsets[0], object.actividadFavorita);
  writer.writeString(offsets[1], object.avatarHexColor);
  writer.writeString(offsets[2], object.comidaFavorita);
  writer.writeString(offsets[3], object.nombre);
  writer.writeLong(offsets[4], object.tableroPrincipalId);
  writer.writeBool(offsets[5], object.vozFemenina);
}

PerfilNino _perfilNinoDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = PerfilNino();
  object.actividadFavorita = reader.readStringOrNull(offsets[0]);
  object.avatarHexColor = reader.readString(offsets[1]);
  object.comidaFavorita = reader.readStringOrNull(offsets[2]);
  object.id = id;
  object.nombre = reader.readString(offsets[3]);
  object.tableroPrincipalId = reader.readLong(offsets[4]);
  object.vozFemenina = reader.readBool(offsets[5]);
  return object;
}

P _perfilNinoDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readStringOrNull(offset)) as P;
    case 1:
      return (reader.readString(offset)) as P;
    case 2:
      return (reader.readStringOrNull(offset)) as P;
    case 3:
      return (reader.readString(offset)) as P;
    case 4:
      return (reader.readLong(offset)) as P;
    case 5:
      return (reader.readBool(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

Id _perfilNinoGetId(PerfilNino object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _perfilNinoGetLinks(PerfilNino object) {
  return [];
}

void _perfilNinoAttach(IsarCollection<dynamic> col, Id id, PerfilNino object) {
  object.id = id;
}

extension PerfilNinoQueryWhereSort
    on QueryBuilder<PerfilNino, PerfilNino, QWhere> {
  QueryBuilder<PerfilNino, PerfilNino, QAfterWhere> anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }
}

extension PerfilNinoQueryWhere
    on QueryBuilder<PerfilNino, PerfilNino, QWhereClause> {
  QueryBuilder<PerfilNino, PerfilNino, QAfterWhereClause> idEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(
        lower: id,
        upper: id,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterWhereClause> idNotEqualTo(Id id) {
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

  QueryBuilder<PerfilNino, PerfilNino, QAfterWhereClause> idGreaterThan(Id id,
      {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.greaterThan(lower: id, includeLower: include),
      );
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterWhereClause> idLessThan(Id id,
      {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.lessThan(upper: id, includeUpper: include),
      );
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterWhereClause> idBetween(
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

extension PerfilNinoQueryFilter
    on QueryBuilder<PerfilNino, PerfilNino, QFilterCondition> {
  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      actividadFavoritaIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'actividadFavorita',
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      actividadFavoritaIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'actividadFavorita',
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      actividadFavoritaEqualTo(
    String? value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'actividadFavorita',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      actividadFavoritaGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'actividadFavorita',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      actividadFavoritaLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'actividadFavorita',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      actividadFavoritaBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'actividadFavorita',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      actividadFavoritaStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'actividadFavorita',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      actividadFavoritaEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'actividadFavorita',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      actividadFavoritaContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'actividadFavorita',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      actividadFavoritaMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'actividadFavorita',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      actividadFavoritaIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'actividadFavorita',
        value: '',
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      actividadFavoritaIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'actividadFavorita',
        value: '',
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      avatarHexColorEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'avatarHexColor',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      avatarHexColorGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'avatarHexColor',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      avatarHexColorLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'avatarHexColor',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      avatarHexColorBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'avatarHexColor',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      avatarHexColorStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'avatarHexColor',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      avatarHexColorEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'avatarHexColor',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      avatarHexColorContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'avatarHexColor',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      avatarHexColorMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'avatarHexColor',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      avatarHexColorIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'avatarHexColor',
        value: '',
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      avatarHexColorIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'avatarHexColor',
        value: '',
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      comidaFavoritaIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'comidaFavorita',
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      comidaFavoritaIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'comidaFavorita',
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      comidaFavoritaEqualTo(
    String? value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'comidaFavorita',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      comidaFavoritaGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'comidaFavorita',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      comidaFavoritaLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'comidaFavorita',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      comidaFavoritaBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'comidaFavorita',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      comidaFavoritaStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'comidaFavorita',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      comidaFavoritaEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'comidaFavorita',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      comidaFavoritaContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'comidaFavorita',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      comidaFavoritaMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'comidaFavorita',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      comidaFavoritaIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'comidaFavorita',
        value: '',
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      comidaFavoritaIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'comidaFavorita',
        value: '',
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition> idEqualTo(
      Id value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition> idGreaterThan(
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

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition> idLessThan(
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

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition> idBetween(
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

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition> nombreEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'nombre',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition> nombreGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'nombre',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition> nombreLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'nombre',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition> nombreBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'nombre',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition> nombreStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'nombre',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition> nombreEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'nombre',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition> nombreContains(
      String value,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'nombre',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition> nombreMatches(
      String pattern,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'nombre',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition> nombreIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'nombre',
        value: '',
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      nombreIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'nombre',
        value: '',
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      tableroPrincipalIdEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'tableroPrincipalId',
        value: value,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      tableroPrincipalIdGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'tableroPrincipalId',
        value: value,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      tableroPrincipalIdLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'tableroPrincipalId',
        value: value,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      tableroPrincipalIdBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'tableroPrincipalId',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterFilterCondition>
      vozFemeninaEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'vozFemenina',
        value: value,
      ));
    });
  }
}

extension PerfilNinoQueryObject
    on QueryBuilder<PerfilNino, PerfilNino, QFilterCondition> {}

extension PerfilNinoQueryLinks
    on QueryBuilder<PerfilNino, PerfilNino, QFilterCondition> {}

extension PerfilNinoQuerySortBy
    on QueryBuilder<PerfilNino, PerfilNino, QSortBy> {
  QueryBuilder<PerfilNino, PerfilNino, QAfterSortBy> sortByActividadFavorita() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'actividadFavorita', Sort.asc);
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterSortBy>
      sortByActividadFavoritaDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'actividadFavorita', Sort.desc);
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterSortBy> sortByAvatarHexColor() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'avatarHexColor', Sort.asc);
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterSortBy>
      sortByAvatarHexColorDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'avatarHexColor', Sort.desc);
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterSortBy> sortByComidaFavorita() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'comidaFavorita', Sort.asc);
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterSortBy>
      sortByComidaFavoritaDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'comidaFavorita', Sort.desc);
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterSortBy> sortByNombre() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'nombre', Sort.asc);
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterSortBy> sortByNombreDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'nombre', Sort.desc);
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterSortBy>
      sortByTableroPrincipalId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'tableroPrincipalId', Sort.asc);
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterSortBy>
      sortByTableroPrincipalIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'tableroPrincipalId', Sort.desc);
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterSortBy> sortByVozFemenina() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'vozFemenina', Sort.asc);
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterSortBy> sortByVozFemeninaDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'vozFemenina', Sort.desc);
    });
  }
}

extension PerfilNinoQuerySortThenBy
    on QueryBuilder<PerfilNino, PerfilNino, QSortThenBy> {
  QueryBuilder<PerfilNino, PerfilNino, QAfterSortBy> thenByActividadFavorita() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'actividadFavorita', Sort.asc);
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterSortBy>
      thenByActividadFavoritaDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'actividadFavorita', Sort.desc);
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterSortBy> thenByAvatarHexColor() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'avatarHexColor', Sort.asc);
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterSortBy>
      thenByAvatarHexColorDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'avatarHexColor', Sort.desc);
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterSortBy> thenByComidaFavorita() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'comidaFavorita', Sort.asc);
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterSortBy>
      thenByComidaFavoritaDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'comidaFavorita', Sort.desc);
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterSortBy> thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterSortBy> thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterSortBy> thenByNombre() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'nombre', Sort.asc);
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterSortBy> thenByNombreDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'nombre', Sort.desc);
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterSortBy>
      thenByTableroPrincipalId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'tableroPrincipalId', Sort.asc);
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterSortBy>
      thenByTableroPrincipalIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'tableroPrincipalId', Sort.desc);
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterSortBy> thenByVozFemenina() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'vozFemenina', Sort.asc);
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QAfterSortBy> thenByVozFemeninaDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'vozFemenina', Sort.desc);
    });
  }
}

extension PerfilNinoQueryWhereDistinct
    on QueryBuilder<PerfilNino, PerfilNino, QDistinct> {
  QueryBuilder<PerfilNino, PerfilNino, QDistinct> distinctByActividadFavorita(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'actividadFavorita',
          caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QDistinct> distinctByAvatarHexColor(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'avatarHexColor',
          caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QDistinct> distinctByComidaFavorita(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'comidaFavorita',
          caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QDistinct> distinctByNombre(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'nombre', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QDistinct>
      distinctByTableroPrincipalId() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'tableroPrincipalId');
    });
  }

  QueryBuilder<PerfilNino, PerfilNino, QDistinct> distinctByVozFemenina() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'vozFemenina');
    });
  }
}

extension PerfilNinoQueryProperty
    on QueryBuilder<PerfilNino, PerfilNino, QQueryProperty> {
  QueryBuilder<PerfilNino, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<PerfilNino, String?, QQueryOperations>
      actividadFavoritaProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'actividadFavorita');
    });
  }

  QueryBuilder<PerfilNino, String, QQueryOperations> avatarHexColorProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'avatarHexColor');
    });
  }

  QueryBuilder<PerfilNino, String?, QQueryOperations> comidaFavoritaProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'comidaFavorita');
    });
  }

  QueryBuilder<PerfilNino, String, QQueryOperations> nombreProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'nombre');
    });
  }

  QueryBuilder<PerfilNino, int, QQueryOperations> tableroPrincipalIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'tableroPrincipalId');
    });
  }

  QueryBuilder<PerfilNino, bool, QQueryOperations> vozFemeninaProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'vozFemenina');
    });
  }
}
