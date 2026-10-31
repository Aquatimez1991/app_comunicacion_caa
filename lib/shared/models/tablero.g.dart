// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tablero.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetTableroCollection on Isar {
  IsarCollection<Tablero> get tableros => this.collection();
}

const TableroSchema = CollectionSchema(
  name: r'Tablero',
  id: 7668654015417047508,
  properties: {
    r'cantidadColumnas': PropertySchema(
      id: 0,
      name: r'cantidadColumnas',
      type: IsarType.long,
    ),
    r'esPrincipal': PropertySchema(
      id: 1,
      name: r'esPrincipal',
      type: IsarType.bool,
    ),
    r'nombre': PropertySchema(
      id: 2,
      name: r'nombre',
      type: IsarType.string,
    )
  },
  estimateSize: _tableroEstimateSize,
  serialize: _tableroSerialize,
  deserialize: _tableroDeserialize,
  deserializeProp: _tableroDeserializeProp,
  idName: r'id',
  indexes: {},
  links: {
    r'pictogramas': LinkSchema(
      id: 2050886125038525606,
      name: r'pictogramas',
      target: r'Pictograma',
      single: false,
      linkName: r'tableroPadre',
    )
  },
  embeddedSchemas: {},
  getId: _tableroGetId,
  getLinks: _tableroGetLinks,
  attach: _tableroAttach,
  version: '3.1.0+1',
);

int _tableroEstimateSize(
  Tablero object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  bytesCount += 3 + object.nombre.length * 3;
  return bytesCount;
}

void _tableroSerialize(
  Tablero object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeLong(offsets[0], object.cantidadColumnas);
  writer.writeBool(offsets[1], object.esPrincipal);
  writer.writeString(offsets[2], object.nombre);
}

Tablero _tableroDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = Tablero();
  object.cantidadColumnas = reader.readLong(offsets[0]);
  object.esPrincipal = reader.readBool(offsets[1]);
  object.id = id;
  object.nombre = reader.readString(offsets[2]);
  return object;
}

P _tableroDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readLong(offset)) as P;
    case 1:
      return (reader.readBool(offset)) as P;
    case 2:
      return (reader.readString(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

Id _tableroGetId(Tablero object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _tableroGetLinks(Tablero object) {
  return [object.pictogramas];
}

void _tableroAttach(IsarCollection<dynamic> col, Id id, Tablero object) {
  object.id = id;
  object.pictogramas
      .attach(col, col.isar.collection<Pictograma>(), r'pictogramas', id);
}

extension TableroQueryWhereSort on QueryBuilder<Tablero, Tablero, QWhere> {
  QueryBuilder<Tablero, Tablero, QAfterWhere> anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }
}

extension TableroQueryWhere on QueryBuilder<Tablero, Tablero, QWhereClause> {
  QueryBuilder<Tablero, Tablero, QAfterWhereClause> idEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(
        lower: id,
        upper: id,
      ));
    });
  }

  QueryBuilder<Tablero, Tablero, QAfterWhereClause> idNotEqualTo(Id id) {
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

  QueryBuilder<Tablero, Tablero, QAfterWhereClause> idGreaterThan(Id id,
      {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.greaterThan(lower: id, includeLower: include),
      );
    });
  }

  QueryBuilder<Tablero, Tablero, QAfterWhereClause> idLessThan(Id id,
      {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.lessThan(upper: id, includeUpper: include),
      );
    });
  }

  QueryBuilder<Tablero, Tablero, QAfterWhereClause> idBetween(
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

extension TableroQueryFilter
    on QueryBuilder<Tablero, Tablero, QFilterCondition> {
  QueryBuilder<Tablero, Tablero, QAfterFilterCondition> cantidadColumnasEqualTo(
      int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'cantidadColumnas',
        value: value,
      ));
    });
  }

  QueryBuilder<Tablero, Tablero, QAfterFilterCondition>
      cantidadColumnasGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'cantidadColumnas',
        value: value,
      ));
    });
  }

  QueryBuilder<Tablero, Tablero, QAfterFilterCondition>
      cantidadColumnasLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'cantidadColumnas',
        value: value,
      ));
    });
  }

  QueryBuilder<Tablero, Tablero, QAfterFilterCondition> cantidadColumnasBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'cantidadColumnas',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<Tablero, Tablero, QAfterFilterCondition> esPrincipalEqualTo(
      bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'esPrincipal',
        value: value,
      ));
    });
  }

  QueryBuilder<Tablero, Tablero, QAfterFilterCondition> idEqualTo(Id value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<Tablero, Tablero, QAfterFilterCondition> idGreaterThan(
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

  QueryBuilder<Tablero, Tablero, QAfterFilterCondition> idLessThan(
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

  QueryBuilder<Tablero, Tablero, QAfterFilterCondition> idBetween(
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

  QueryBuilder<Tablero, Tablero, QAfterFilterCondition> nombreEqualTo(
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

  QueryBuilder<Tablero, Tablero, QAfterFilterCondition> nombreGreaterThan(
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

  QueryBuilder<Tablero, Tablero, QAfterFilterCondition> nombreLessThan(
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

  QueryBuilder<Tablero, Tablero, QAfterFilterCondition> nombreBetween(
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

  QueryBuilder<Tablero, Tablero, QAfterFilterCondition> nombreStartsWith(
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

  QueryBuilder<Tablero, Tablero, QAfterFilterCondition> nombreEndsWith(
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

  QueryBuilder<Tablero, Tablero, QAfterFilterCondition> nombreContains(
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

  QueryBuilder<Tablero, Tablero, QAfterFilterCondition> nombreMatches(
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

  QueryBuilder<Tablero, Tablero, QAfterFilterCondition> nombreIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'nombre',
        value: '',
      ));
    });
  }

  QueryBuilder<Tablero, Tablero, QAfterFilterCondition> nombreIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'nombre',
        value: '',
      ));
    });
  }
}

extension TableroQueryObject
    on QueryBuilder<Tablero, Tablero, QFilterCondition> {}

extension TableroQueryLinks
    on QueryBuilder<Tablero, Tablero, QFilterCondition> {
  QueryBuilder<Tablero, Tablero, QAfterFilterCondition> pictogramas(
      FilterQuery<Pictograma> q) {
    return QueryBuilder.apply(this, (query) {
      return query.link(q, r'pictogramas');
    });
  }

  QueryBuilder<Tablero, Tablero, QAfterFilterCondition>
      pictogramasLengthEqualTo(int length) {
    return QueryBuilder.apply(this, (query) {
      return query.linkLength(r'pictogramas', length, true, length, true);
    });
  }

  QueryBuilder<Tablero, Tablero, QAfterFilterCondition> pictogramasIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.linkLength(r'pictogramas', 0, true, 0, true);
    });
  }

  QueryBuilder<Tablero, Tablero, QAfterFilterCondition>
      pictogramasIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.linkLength(r'pictogramas', 0, false, 999999, true);
    });
  }

  QueryBuilder<Tablero, Tablero, QAfterFilterCondition>
      pictogramasLengthLessThan(
    int length, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.linkLength(r'pictogramas', 0, true, length, include);
    });
  }

  QueryBuilder<Tablero, Tablero, QAfterFilterCondition>
      pictogramasLengthGreaterThan(
    int length, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.linkLength(r'pictogramas', length, include, 999999, true);
    });
  }

  QueryBuilder<Tablero, Tablero, QAfterFilterCondition>
      pictogramasLengthBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.linkLength(
          r'pictogramas', lower, includeLower, upper, includeUpper);
    });
  }
}

extension TableroQuerySortBy on QueryBuilder<Tablero, Tablero, QSortBy> {
  QueryBuilder<Tablero, Tablero, QAfterSortBy> sortByCantidadColumnas() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cantidadColumnas', Sort.asc);
    });
  }

  QueryBuilder<Tablero, Tablero, QAfterSortBy> sortByCantidadColumnasDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cantidadColumnas', Sort.desc);
    });
  }

  QueryBuilder<Tablero, Tablero, QAfterSortBy> sortByEsPrincipal() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'esPrincipal', Sort.asc);
    });
  }

  QueryBuilder<Tablero, Tablero, QAfterSortBy> sortByEsPrincipalDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'esPrincipal', Sort.desc);
    });
  }

  QueryBuilder<Tablero, Tablero, QAfterSortBy> sortByNombre() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'nombre', Sort.asc);
    });
  }

  QueryBuilder<Tablero, Tablero, QAfterSortBy> sortByNombreDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'nombre', Sort.desc);
    });
  }
}

extension TableroQuerySortThenBy
    on QueryBuilder<Tablero, Tablero, QSortThenBy> {
  QueryBuilder<Tablero, Tablero, QAfterSortBy> thenByCantidadColumnas() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cantidadColumnas', Sort.asc);
    });
  }

  QueryBuilder<Tablero, Tablero, QAfterSortBy> thenByCantidadColumnasDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cantidadColumnas', Sort.desc);
    });
  }

  QueryBuilder<Tablero, Tablero, QAfterSortBy> thenByEsPrincipal() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'esPrincipal', Sort.asc);
    });
  }

  QueryBuilder<Tablero, Tablero, QAfterSortBy> thenByEsPrincipalDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'esPrincipal', Sort.desc);
    });
  }

  QueryBuilder<Tablero, Tablero, QAfterSortBy> thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<Tablero, Tablero, QAfterSortBy> thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<Tablero, Tablero, QAfterSortBy> thenByNombre() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'nombre', Sort.asc);
    });
  }

  QueryBuilder<Tablero, Tablero, QAfterSortBy> thenByNombreDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'nombre', Sort.desc);
    });
  }
}

extension TableroQueryWhereDistinct
    on QueryBuilder<Tablero, Tablero, QDistinct> {
  QueryBuilder<Tablero, Tablero, QDistinct> distinctByCantidadColumnas() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'cantidadColumnas');
    });
  }

  QueryBuilder<Tablero, Tablero, QDistinct> distinctByEsPrincipal() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'esPrincipal');
    });
  }

  QueryBuilder<Tablero, Tablero, QDistinct> distinctByNombre(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'nombre', caseSensitive: caseSensitive);
    });
  }
}

extension TableroQueryProperty
    on QueryBuilder<Tablero, Tablero, QQueryProperty> {
  QueryBuilder<Tablero, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<Tablero, int, QQueryOperations> cantidadColumnasProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'cantidadColumnas');
    });
  }

  QueryBuilder<Tablero, bool, QQueryOperations> esPrincipalProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'esPrincipal');
    });
  }

  QueryBuilder<Tablero, String, QQueryOperations> nombreProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'nombre');
    });
  }
}
