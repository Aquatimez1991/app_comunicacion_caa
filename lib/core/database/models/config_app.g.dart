// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'config_app.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetConfigAppCollection on Isar {
  IsarCollection<ConfigApp> get configApps => this.collection();
}

const ConfigAppSchema = CollectionSchema(
  name: r'ConfigApp',
  id: 6981476877688191733,
  properties: {
    r'actividadFavorita': PropertySchema(
      id: 0,
      name: r'actividadFavorita',
      type: IsarType.string,
    ),
    r'comidaFavorita': PropertySchema(
      id: 1,
      name: r'comidaFavorita',
      type: IsarType.string,
    ),
    r'isFirstRun': PropertySchema(
      id: 2,
      name: r'isFirstRun',
      type: IsarType.bool,
    ),
    r'nombreNino': PropertySchema(
      id: 3,
      name: r'nombreNino',
      type: IsarType.string,
    ),
    r'nombreTutor': PropertySchema(
      id: 4,
      name: r'nombreTutor',
      type: IsarType.string,
    ),
    r'vozFemenina': PropertySchema(
      id: 5,
      name: r'vozFemenina',
      type: IsarType.bool,
    )
  },
  estimateSize: _configAppEstimateSize,
  serialize: _configAppSerialize,
  deserialize: _configAppDeserialize,
  deserializeProp: _configAppDeserializeProp,
  idName: r'id',
  indexes: {},
  links: {},
  embeddedSchemas: {},
  getId: _configAppGetId,
  getLinks: _configAppGetLinks,
  attach: _configAppAttach,
  version: '3.1.0+1',
);

int _configAppEstimateSize(
  ConfigApp object,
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
  {
    final value = object.comidaFavorita;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  {
    final value = object.nombreNino;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  {
    final value = object.nombreTutor;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  return bytesCount;
}

void _configAppSerialize(
  ConfigApp object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeString(offsets[0], object.actividadFavorita);
  writer.writeString(offsets[1], object.comidaFavorita);
  writer.writeBool(offsets[2], object.isFirstRun);
  writer.writeString(offsets[3], object.nombreNino);
  writer.writeString(offsets[4], object.nombreTutor);
  writer.writeBool(offsets[5], object.vozFemenina);
}

ConfigApp _configAppDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = ConfigApp();
  object.actividadFavorita = reader.readStringOrNull(offsets[0]);
  object.comidaFavorita = reader.readStringOrNull(offsets[1]);
  object.id = id;
  object.isFirstRun = reader.readBool(offsets[2]);
  object.nombreNino = reader.readStringOrNull(offsets[3]);
  object.nombreTutor = reader.readStringOrNull(offsets[4]);
  object.vozFemenina = reader.readBool(offsets[5]);
  return object;
}

P _configAppDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readStringOrNull(offset)) as P;
    case 1:
      return (reader.readStringOrNull(offset)) as P;
    case 2:
      return (reader.readBool(offset)) as P;
    case 3:
      return (reader.readStringOrNull(offset)) as P;
    case 4:
      return (reader.readStringOrNull(offset)) as P;
    case 5:
      return (reader.readBool(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

Id _configAppGetId(ConfigApp object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _configAppGetLinks(ConfigApp object) {
  return [];
}

void _configAppAttach(IsarCollection<dynamic> col, Id id, ConfigApp object) {
  object.id = id;
}

extension ConfigAppQueryWhereSort
    on QueryBuilder<ConfigApp, ConfigApp, QWhere> {
  QueryBuilder<ConfigApp, ConfigApp, QAfterWhere> anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }
}

extension ConfigAppQueryWhere
    on QueryBuilder<ConfigApp, ConfigApp, QWhereClause> {
  QueryBuilder<ConfigApp, ConfigApp, QAfterWhereClause> idEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(
        lower: id,
        upper: id,
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterWhereClause> idNotEqualTo(Id id) {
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

  QueryBuilder<ConfigApp, ConfigApp, QAfterWhereClause> idGreaterThan(Id id,
      {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.greaterThan(lower: id, includeLower: include),
      );
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterWhereClause> idLessThan(Id id,
      {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.lessThan(upper: id, includeUpper: include),
      );
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterWhereClause> idBetween(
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

extension ConfigAppQueryFilter
    on QueryBuilder<ConfigApp, ConfigApp, QFilterCondition> {
  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition>
      actividadFavoritaIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'actividadFavorita',
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition>
      actividadFavoritaIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'actividadFavorita',
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition>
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

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition>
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

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition>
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

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition>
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

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition>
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

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition>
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

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition>
      actividadFavoritaContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'actividadFavorita',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition>
      actividadFavoritaMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'actividadFavorita',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition>
      actividadFavoritaIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'actividadFavorita',
        value: '',
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition>
      actividadFavoritaIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'actividadFavorita',
        value: '',
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition>
      comidaFavoritaIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'comidaFavorita',
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition>
      comidaFavoritaIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'comidaFavorita',
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition>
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

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition>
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

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition>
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

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition>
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

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition>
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

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition>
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

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition>
      comidaFavoritaContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'comidaFavorita',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition>
      comidaFavoritaMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'comidaFavorita',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition>
      comidaFavoritaIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'comidaFavorita',
        value: '',
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition>
      comidaFavoritaIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'comidaFavorita',
        value: '',
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition> idEqualTo(
      Id value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition> idGreaterThan(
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

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition> idLessThan(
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

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition> idBetween(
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

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition> isFirstRunEqualTo(
      bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'isFirstRun',
        value: value,
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition> nombreNinoIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'nombreNino',
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition>
      nombreNinoIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'nombreNino',
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition> nombreNinoEqualTo(
    String? value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'nombreNino',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition>
      nombreNinoGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'nombreNino',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition> nombreNinoLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'nombreNino',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition> nombreNinoBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'nombreNino',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition>
      nombreNinoStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'nombreNino',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition> nombreNinoEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'nombreNino',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition> nombreNinoContains(
      String value,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'nombreNino',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition> nombreNinoMatches(
      String pattern,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'nombreNino',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition>
      nombreNinoIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'nombreNino',
        value: '',
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition>
      nombreNinoIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'nombreNino',
        value: '',
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition>
      nombreTutorIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'nombreTutor',
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition>
      nombreTutorIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'nombreTutor',
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition> nombreTutorEqualTo(
    String? value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'nombreTutor',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition>
      nombreTutorGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'nombreTutor',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition> nombreTutorLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'nombreTutor',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition> nombreTutorBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'nombreTutor',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition>
      nombreTutorStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'nombreTutor',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition> nombreTutorEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'nombreTutor',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition> nombreTutorContains(
      String value,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'nombreTutor',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition> nombreTutorMatches(
      String pattern,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'nombreTutor',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition>
      nombreTutorIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'nombreTutor',
        value: '',
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition>
      nombreTutorIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'nombreTutor',
        value: '',
      ));
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterFilterCondition> vozFemeninaEqualTo(
      bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'vozFemenina',
        value: value,
      ));
    });
  }
}

extension ConfigAppQueryObject
    on QueryBuilder<ConfigApp, ConfigApp, QFilterCondition> {}

extension ConfigAppQueryLinks
    on QueryBuilder<ConfigApp, ConfigApp, QFilterCondition> {}

extension ConfigAppQuerySortBy on QueryBuilder<ConfigApp, ConfigApp, QSortBy> {
  QueryBuilder<ConfigApp, ConfigApp, QAfterSortBy> sortByActividadFavorita() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'actividadFavorita', Sort.asc);
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterSortBy>
      sortByActividadFavoritaDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'actividadFavorita', Sort.desc);
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterSortBy> sortByComidaFavorita() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'comidaFavorita', Sort.asc);
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterSortBy> sortByComidaFavoritaDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'comidaFavorita', Sort.desc);
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterSortBy> sortByIsFirstRun() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isFirstRun', Sort.asc);
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterSortBy> sortByIsFirstRunDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isFirstRun', Sort.desc);
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterSortBy> sortByNombreNino() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'nombreNino', Sort.asc);
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterSortBy> sortByNombreNinoDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'nombreNino', Sort.desc);
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterSortBy> sortByNombreTutor() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'nombreTutor', Sort.asc);
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterSortBy> sortByNombreTutorDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'nombreTutor', Sort.desc);
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterSortBy> sortByVozFemenina() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'vozFemenina', Sort.asc);
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterSortBy> sortByVozFemeninaDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'vozFemenina', Sort.desc);
    });
  }
}

extension ConfigAppQuerySortThenBy
    on QueryBuilder<ConfigApp, ConfigApp, QSortThenBy> {
  QueryBuilder<ConfigApp, ConfigApp, QAfterSortBy> thenByActividadFavorita() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'actividadFavorita', Sort.asc);
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterSortBy>
      thenByActividadFavoritaDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'actividadFavorita', Sort.desc);
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterSortBy> thenByComidaFavorita() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'comidaFavorita', Sort.asc);
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterSortBy> thenByComidaFavoritaDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'comidaFavorita', Sort.desc);
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterSortBy> thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterSortBy> thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterSortBy> thenByIsFirstRun() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isFirstRun', Sort.asc);
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterSortBy> thenByIsFirstRunDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isFirstRun', Sort.desc);
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterSortBy> thenByNombreNino() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'nombreNino', Sort.asc);
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterSortBy> thenByNombreNinoDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'nombreNino', Sort.desc);
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterSortBy> thenByNombreTutor() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'nombreTutor', Sort.asc);
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterSortBy> thenByNombreTutorDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'nombreTutor', Sort.desc);
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterSortBy> thenByVozFemenina() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'vozFemenina', Sort.asc);
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QAfterSortBy> thenByVozFemeninaDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'vozFemenina', Sort.desc);
    });
  }
}

extension ConfigAppQueryWhereDistinct
    on QueryBuilder<ConfigApp, ConfigApp, QDistinct> {
  QueryBuilder<ConfigApp, ConfigApp, QDistinct> distinctByActividadFavorita(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'actividadFavorita',
          caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QDistinct> distinctByComidaFavorita(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'comidaFavorita',
          caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QDistinct> distinctByIsFirstRun() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'isFirstRun');
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QDistinct> distinctByNombreNino(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'nombreNino', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QDistinct> distinctByNombreTutor(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'nombreTutor', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ConfigApp, ConfigApp, QDistinct> distinctByVozFemenina() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'vozFemenina');
    });
  }
}

extension ConfigAppQueryProperty
    on QueryBuilder<ConfigApp, ConfigApp, QQueryProperty> {
  QueryBuilder<ConfigApp, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<ConfigApp, String?, QQueryOperations>
      actividadFavoritaProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'actividadFavorita');
    });
  }

  QueryBuilder<ConfigApp, String?, QQueryOperations> comidaFavoritaProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'comidaFavorita');
    });
  }

  QueryBuilder<ConfigApp, bool, QQueryOperations> isFirstRunProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'isFirstRun');
    });
  }

  QueryBuilder<ConfigApp, String?, QQueryOperations> nombreNinoProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'nombreNino');
    });
  }

  QueryBuilder<ConfigApp, String?, QQueryOperations> nombreTutorProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'nombreTutor');
    });
  }

  QueryBuilder<ConfigApp, bool, QQueryOperations> vozFemeninaProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'vozFemenina');
    });
  }
}
