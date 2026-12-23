// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $AccountsTable extends Accounts
    with TableInfo<$AccountsTable, AccountRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AccountsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 100),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _accountTypeMeta =
      const VerificationMeta('accountType');
  @override
  late final GeneratedColumn<String> accountType = GeneratedColumn<String>(
      'account_type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _subtypeMeta =
      const VerificationMeta('subtype');
  @override
  late final GeneratedColumn<String> subtype = GeneratedColumn<String>(
      'subtype', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('other'));
  static const VerificationMeta _currencyMeta =
      const VerificationMeta('currency');
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
      'currency', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 3, maxTextLength: 6),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
      'icon', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _colorHexMeta =
      const VerificationMeta('colorHex');
  @override
  late final GeneratedColumn<String> colorHex = GeneratedColumn<String>(
      'color_hex', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _isArchivedMeta =
      const VerificationMeta('isArchived');
  @override
  late final GeneratedColumn<bool> isArchived = GeneratedColumn<bool>(
      'is_archived', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_archived" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _sortOrderMeta =
      const VerificationMeta('sortOrder');
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
      'sort_order', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>('created_at', aliasedName, false,
              type: DriftSqlType.int, requiredDuringInsert: true)
          .withConverter<DateTime>($AccountsTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>('updated_at', aliasedName, false,
              type: DriftSqlType.int, requiredDuringInsert: true)
          .withConverter<DateTime>($AccountsTable.$converterupdatedAt);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        name,
        accountType,
        subtype,
        currency,
        icon,
        colorHex,
        isArchived,
        sortOrder,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'accounts';
  @override
  VerificationContext validateIntegrity(Insertable<AccountRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('account_type')) {
      context.handle(
          _accountTypeMeta,
          accountType.isAcceptableOrUnknown(
              data['account_type']!, _accountTypeMeta));
    } else if (isInserting) {
      context.missing(_accountTypeMeta);
    }
    if (data.containsKey('subtype')) {
      context.handle(_subtypeMeta,
          subtype.isAcceptableOrUnknown(data['subtype']!, _subtypeMeta));
    }
    if (data.containsKey('currency')) {
      context.handle(_currencyMeta,
          currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta));
    } else if (isInserting) {
      context.missing(_currencyMeta);
    }
    if (data.containsKey('icon')) {
      context.handle(
          _iconMeta, icon.isAcceptableOrUnknown(data['icon']!, _iconMeta));
    }
    if (data.containsKey('color_hex')) {
      context.handle(_colorHexMeta,
          colorHex.isAcceptableOrUnknown(data['color_hex']!, _colorHexMeta));
    }
    if (data.containsKey('is_archived')) {
      context.handle(
          _isArchivedMeta,
          isArchived.isAcceptableOrUnknown(
              data['is_archived']!, _isArchivedMeta));
    }
    if (data.containsKey('sort_order')) {
      context.handle(_sortOrderMeta,
          sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AccountRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AccountRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      accountType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}account_type'])!,
      subtype: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}subtype'])!,
      currency: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}currency'])!,
      icon: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}icon']),
      colorHex: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}color_hex']),
      isArchived: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_archived'])!,
      sortOrder: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}sort_order'])!,
      createdAt: $AccountsTable.$convertercreatedAt.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}created_at'])!),
      updatedAt: $AccountsTable.$converterupdatedAt.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!),
    );
  }

  @override
  $AccountsTable createAlias(String alias) {
    return $AccountsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const EpochMillisConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const EpochMillisConverter();
}

class AccountRow extends DataClass implements Insertable<AccountRow> {
  final String id;
  final String name;

  /// Strictly segregated workspace type: 'daily' or 'investment'.
  final String accountType;

  /// Descriptive classification: 'bank', 'e_wallet', 'credit_card', 'cash',
  /// 'brokerage', or 'other'.
  final String subtype;

  /// Uppercase ISO 4217 code (e.g., 'IDR', 'USD', 'SGD').
  final String currency;
  final String? icon;
  final String? colorHex;
  final bool isArchived;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;
  const AccountRow(
      {required this.id,
      required this.name,
      required this.accountType,
      required this.subtype,
      required this.currency,
      this.icon,
      this.colorHex,
      required this.isArchived,
      required this.sortOrder,
      required this.createdAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['account_type'] = Variable<String>(accountType);
    map['subtype'] = Variable<String>(subtype);
    map['currency'] = Variable<String>(currency);
    if (!nullToAbsent || icon != null) {
      map['icon'] = Variable<String>(icon);
    }
    if (!nullToAbsent || colorHex != null) {
      map['color_hex'] = Variable<String>(colorHex);
    }
    map['is_archived'] = Variable<bool>(isArchived);
    map['sort_order'] = Variable<int>(sortOrder);
    {
      map['created_at'] =
          Variable<int>($AccountsTable.$convertercreatedAt.toSql(createdAt));
    }
    {
      map['updated_at'] =
          Variable<int>($AccountsTable.$converterupdatedAt.toSql(updatedAt));
    }
    return map;
  }

  AccountsCompanion toCompanion(bool nullToAbsent) {
    return AccountsCompanion(
      id: Value(id),
      name: Value(name),
      accountType: Value(accountType),
      subtype: Value(subtype),
      currency: Value(currency),
      icon: icon == null && nullToAbsent ? const Value.absent() : Value(icon),
      colorHex: colorHex == null && nullToAbsent
          ? const Value.absent()
          : Value(colorHex),
      isArchived: Value(isArchived),
      sortOrder: Value(sortOrder),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory AccountRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AccountRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      accountType: serializer.fromJson<String>(json['accountType']),
      subtype: serializer.fromJson<String>(json['subtype']),
      currency: serializer.fromJson<String>(json['currency']),
      icon: serializer.fromJson<String?>(json['icon']),
      colorHex: serializer.fromJson<String?>(json['colorHex']),
      isArchived: serializer.fromJson<bool>(json['isArchived']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'accountType': serializer.toJson<String>(accountType),
      'subtype': serializer.toJson<String>(subtype),
      'currency': serializer.toJson<String>(currency),
      'icon': serializer.toJson<String?>(icon),
      'colorHex': serializer.toJson<String?>(colorHex),
      'isArchived': serializer.toJson<bool>(isArchived),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  AccountRow copyWith(
          {String? id,
          String? name,
          String? accountType,
          String? subtype,
          String? currency,
          Value<String?> icon = const Value.absent(),
          Value<String?> colorHex = const Value.absent(),
          bool? isArchived,
          int? sortOrder,
          DateTime? createdAt,
          DateTime? updatedAt}) =>
      AccountRow(
        id: id ?? this.id,
        name: name ?? this.name,
        accountType: accountType ?? this.accountType,
        subtype: subtype ?? this.subtype,
        currency: currency ?? this.currency,
        icon: icon.present ? icon.value : this.icon,
        colorHex: colorHex.present ? colorHex.value : this.colorHex,
        isArchived: isArchived ?? this.isArchived,
        sortOrder: sortOrder ?? this.sortOrder,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  AccountRow copyWithCompanion(AccountsCompanion data) {
    return AccountRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      accountType:
          data.accountType.present ? data.accountType.value : this.accountType,
      subtype: data.subtype.present ? data.subtype.value : this.subtype,
      currency: data.currency.present ? data.currency.value : this.currency,
      icon: data.icon.present ? data.icon.value : this.icon,
      colorHex: data.colorHex.present ? data.colorHex.value : this.colorHex,
      isArchived:
          data.isArchived.present ? data.isArchived.value : this.isArchived,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AccountRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('accountType: $accountType, ')
          ..write('subtype: $subtype, ')
          ..write('currency: $currency, ')
          ..write('icon: $icon, ')
          ..write('colorHex: $colorHex, ')
          ..write('isArchived: $isArchived, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, accountType, subtype, currency,
      icon, colorHex, isArchived, sortOrder, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AccountRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.accountType == this.accountType &&
          other.subtype == this.subtype &&
          other.currency == this.currency &&
          other.icon == this.icon &&
          other.colorHex == this.colorHex &&
          other.isArchived == this.isArchived &&
          other.sortOrder == this.sortOrder &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class AccountsCompanion extends UpdateCompanion<AccountRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> accountType;
  final Value<String> subtype;
  final Value<String> currency;
  final Value<String?> icon;
  final Value<String?> colorHex;
  final Value<bool> isArchived;
  final Value<int> sortOrder;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const AccountsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.accountType = const Value.absent(),
    this.subtype = const Value.absent(),
    this.currency = const Value.absent(),
    this.icon = const Value.absent(),
    this.colorHex = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AccountsCompanion.insert({
    required String id,
    required String name,
    required String accountType,
    this.subtype = const Value.absent(),
    required String currency,
    this.icon = const Value.absent(),
    this.colorHex = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.sortOrder = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        name = Value(name),
        accountType = Value(accountType),
        currency = Value(currency),
        createdAt = Value(createdAt),
        updatedAt = Value(updatedAt);
  static Insertable<AccountRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? accountType,
    Expression<String>? subtype,
    Expression<String>? currency,
    Expression<String>? icon,
    Expression<String>? colorHex,
    Expression<bool>? isArchived,
    Expression<int>? sortOrder,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (accountType != null) 'account_type': accountType,
      if (subtype != null) 'subtype': subtype,
      if (currency != null) 'currency': currency,
      if (icon != null) 'icon': icon,
      if (colorHex != null) 'color_hex': colorHex,
      if (isArchived != null) 'is_archived': isArchived,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AccountsCompanion copyWith(
      {Value<String>? id,
      Value<String>? name,
      Value<String>? accountType,
      Value<String>? subtype,
      Value<String>? currency,
      Value<String?>? icon,
      Value<String?>? colorHex,
      Value<bool>? isArchived,
      Value<int>? sortOrder,
      Value<DateTime>? createdAt,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return AccountsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      accountType: accountType ?? this.accountType,
      subtype: subtype ?? this.subtype,
      currency: currency ?? this.currency,
      icon: icon ?? this.icon,
      colorHex: colorHex ?? this.colorHex,
      isArchived: isArchived ?? this.isArchived,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (accountType.present) {
      map['account_type'] = Variable<String>(accountType.value);
    }
    if (subtype.present) {
      map['subtype'] = Variable<String>(subtype.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (colorHex.present) {
      map['color_hex'] = Variable<String>(colorHex.value);
    }
    if (isArchived.present) {
      map['is_archived'] = Variable<bool>(isArchived.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
          $AccountsTable.$convertercreatedAt.toSql(createdAt.value));
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
          $AccountsTable.$converterupdatedAt.toSql(updatedAt.value));
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AccountsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('accountType: $accountType, ')
          ..write('subtype: $subtype, ')
          ..write('currency: $currency, ')
          ..write('icon: $icon, ')
          ..write('colorHex: $colorHex, ')
          ..write('isArchived: $isArchived, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CategoriesTable extends Categories
    with TableInfo<$CategoriesTable, CategoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _parentIdMeta =
      const VerificationMeta('parentId');
  @override
  late final GeneratedColumn<String> parentId = GeneratedColumn<String>(
      'parent_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 100),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _categoryTypeMeta =
      const VerificationMeta('categoryType');
  @override
  late final GeneratedColumn<String> categoryType = GeneratedColumn<String>(
      'category_type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _depthMeta = const VerificationMeta('depth');
  @override
  late final GeneratedColumn<int> depth = GeneratedColumn<int>(
      'depth', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
      'icon', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _colorHexMeta =
      const VerificationMeta('colorHex');
  @override
  late final GeneratedColumn<String> colorHex = GeneratedColumn<String>(
      'color_hex', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _isArchivedMeta =
      const VerificationMeta('isArchived');
  @override
  late final GeneratedColumn<bool> isArchived = GeneratedColumn<bool>(
      'is_archived', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_archived" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _sortOrderMeta =
      const VerificationMeta('sortOrder');
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
      'sort_order', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _monthlyBudgetCapMinorMeta =
      const VerificationMeta('monthlyBudgetCapMinor');
  @override
  late final GeneratedColumn<int> monthlyBudgetCapMinor = GeneratedColumn<int>(
      'monthly_budget_cap', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _budgetCapCurrencyMeta =
      const VerificationMeta('budgetCapCurrency');
  @override
  late final GeneratedColumn<String> budgetCapCurrency =
      GeneratedColumn<String>('budget_cap_currency', aliasedName, false,
          type: DriftSqlType.string,
          requiredDuringInsert: false,
          defaultValue: const Constant('IDR'));
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>('created_at', aliasedName, false,
              type: DriftSqlType.int, requiredDuringInsert: true)
          .withConverter<DateTime>($CategoriesTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>('updated_at', aliasedName, false,
              type: DriftSqlType.int, requiredDuringInsert: true)
          .withConverter<DateTime>($CategoriesTable.$converterupdatedAt);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        parentId,
        name,
        categoryType,
        depth,
        icon,
        colorHex,
        isArchived,
        sortOrder,
        monthlyBudgetCapMinor,
        budgetCapCurrency,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'categories';
  @override
  VerificationContext validateIntegrity(Insertable<CategoryRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('parent_id')) {
      context.handle(_parentIdMeta,
          parentId.isAcceptableOrUnknown(data['parent_id']!, _parentIdMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('category_type')) {
      context.handle(
          _categoryTypeMeta,
          categoryType.isAcceptableOrUnknown(
              data['category_type']!, _categoryTypeMeta));
    } else if (isInserting) {
      context.missing(_categoryTypeMeta);
    }
    if (data.containsKey('depth')) {
      context.handle(
          _depthMeta, depth.isAcceptableOrUnknown(data['depth']!, _depthMeta));
    }
    if (data.containsKey('icon')) {
      context.handle(
          _iconMeta, icon.isAcceptableOrUnknown(data['icon']!, _iconMeta));
    }
    if (data.containsKey('color_hex')) {
      context.handle(_colorHexMeta,
          colorHex.isAcceptableOrUnknown(data['color_hex']!, _colorHexMeta));
    }
    if (data.containsKey('is_archived')) {
      context.handle(
          _isArchivedMeta,
          isArchived.isAcceptableOrUnknown(
              data['is_archived']!, _isArchivedMeta));
    }
    if (data.containsKey('sort_order')) {
      context.handle(_sortOrderMeta,
          sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta));
    }
    if (data.containsKey('monthly_budget_cap')) {
      context.handle(
          _monthlyBudgetCapMinorMeta,
          monthlyBudgetCapMinor.isAcceptableOrUnknown(
              data['monthly_budget_cap']!, _monthlyBudgetCapMinorMeta));
    }
    if (data.containsKey('budget_cap_currency')) {
      context.handle(
          _budgetCapCurrencyMeta,
          budgetCapCurrency.isAcceptableOrUnknown(
              data['budget_cap_currency']!, _budgetCapCurrencyMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CategoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CategoryRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      parentId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}parent_id']),
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      categoryType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}category_type'])!,
      depth: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}depth'])!,
      icon: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}icon']),
      colorHex: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}color_hex']),
      isArchived: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_archived'])!,
      sortOrder: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}sort_order'])!,
      monthlyBudgetCapMinor: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}monthly_budget_cap']),
      budgetCapCurrency: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}budget_cap_currency'])!,
      createdAt: $CategoriesTable.$convertercreatedAt.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}created_at'])!),
      updatedAt: $CategoriesTable.$converterupdatedAt.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!),
    );
  }

  @override
  $CategoriesTable createAlias(String alias) {
    return $CategoriesTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const EpochMillisConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const EpochMillisConverter();
}

class CategoryRow extends DataClass implements Insertable<CategoryRow> {
  final String id;
  final String? parentId;
  final String name;

  /// One of: 'expense', 'savings', 'investment'.
  final String categoryType;
  final int depth;
  final String? icon;
  final String? colorHex;
  final bool isArchived;
  final int sortOrder;
  final int? monthlyBudgetCapMinor;
  final String budgetCapCurrency;
  final DateTime createdAt;
  final DateTime updatedAt;
  const CategoryRow(
      {required this.id,
      this.parentId,
      required this.name,
      required this.categoryType,
      required this.depth,
      this.icon,
      this.colorHex,
      required this.isArchived,
      required this.sortOrder,
      this.monthlyBudgetCapMinor,
      required this.budgetCapCurrency,
      required this.createdAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || parentId != null) {
      map['parent_id'] = Variable<String>(parentId);
    }
    map['name'] = Variable<String>(name);
    map['category_type'] = Variable<String>(categoryType);
    map['depth'] = Variable<int>(depth);
    if (!nullToAbsent || icon != null) {
      map['icon'] = Variable<String>(icon);
    }
    if (!nullToAbsent || colorHex != null) {
      map['color_hex'] = Variable<String>(colorHex);
    }
    map['is_archived'] = Variable<bool>(isArchived);
    map['sort_order'] = Variable<int>(sortOrder);
    if (!nullToAbsent || monthlyBudgetCapMinor != null) {
      map['monthly_budget_cap'] = Variable<int>(monthlyBudgetCapMinor);
    }
    map['budget_cap_currency'] = Variable<String>(budgetCapCurrency);
    {
      map['created_at'] =
          Variable<int>($CategoriesTable.$convertercreatedAt.toSql(createdAt));
    }
    {
      map['updated_at'] =
          Variable<int>($CategoriesTable.$converterupdatedAt.toSql(updatedAt));
    }
    return map;
  }

  CategoriesCompanion toCompanion(bool nullToAbsent) {
    return CategoriesCompanion(
      id: Value(id),
      parentId: parentId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentId),
      name: Value(name),
      categoryType: Value(categoryType),
      depth: Value(depth),
      icon: icon == null && nullToAbsent ? const Value.absent() : Value(icon),
      colorHex: colorHex == null && nullToAbsent
          ? const Value.absent()
          : Value(colorHex),
      isArchived: Value(isArchived),
      sortOrder: Value(sortOrder),
      monthlyBudgetCapMinor: monthlyBudgetCapMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(monthlyBudgetCapMinor),
      budgetCapCurrency: Value(budgetCapCurrency),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory CategoryRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CategoryRow(
      id: serializer.fromJson<String>(json['id']),
      parentId: serializer.fromJson<String?>(json['parentId']),
      name: serializer.fromJson<String>(json['name']),
      categoryType: serializer.fromJson<String>(json['categoryType']),
      depth: serializer.fromJson<int>(json['depth']),
      icon: serializer.fromJson<String?>(json['icon']),
      colorHex: serializer.fromJson<String?>(json['colorHex']),
      isArchived: serializer.fromJson<bool>(json['isArchived']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      monthlyBudgetCapMinor:
          serializer.fromJson<int?>(json['monthlyBudgetCapMinor']),
      budgetCapCurrency: serializer.fromJson<String>(json['budgetCapCurrency']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'parentId': serializer.toJson<String?>(parentId),
      'name': serializer.toJson<String>(name),
      'categoryType': serializer.toJson<String>(categoryType),
      'depth': serializer.toJson<int>(depth),
      'icon': serializer.toJson<String?>(icon),
      'colorHex': serializer.toJson<String?>(colorHex),
      'isArchived': serializer.toJson<bool>(isArchived),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'monthlyBudgetCapMinor': serializer.toJson<int?>(monthlyBudgetCapMinor),
      'budgetCapCurrency': serializer.toJson<String>(budgetCapCurrency),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CategoryRow copyWith(
          {String? id,
          Value<String?> parentId = const Value.absent(),
          String? name,
          String? categoryType,
          int? depth,
          Value<String?> icon = const Value.absent(),
          Value<String?> colorHex = const Value.absent(),
          bool? isArchived,
          int? sortOrder,
          Value<int?> monthlyBudgetCapMinor = const Value.absent(),
          String? budgetCapCurrency,
          DateTime? createdAt,
          DateTime? updatedAt}) =>
      CategoryRow(
        id: id ?? this.id,
        parentId: parentId.present ? parentId.value : this.parentId,
        name: name ?? this.name,
        categoryType: categoryType ?? this.categoryType,
        depth: depth ?? this.depth,
        icon: icon.present ? icon.value : this.icon,
        colorHex: colorHex.present ? colorHex.value : this.colorHex,
        isArchived: isArchived ?? this.isArchived,
        sortOrder: sortOrder ?? this.sortOrder,
        monthlyBudgetCapMinor: monthlyBudgetCapMinor.present
            ? monthlyBudgetCapMinor.value
            : this.monthlyBudgetCapMinor,
        budgetCapCurrency: budgetCapCurrency ?? this.budgetCapCurrency,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  CategoryRow copyWithCompanion(CategoriesCompanion data) {
    return CategoryRow(
      id: data.id.present ? data.id.value : this.id,
      parentId: data.parentId.present ? data.parentId.value : this.parentId,
      name: data.name.present ? data.name.value : this.name,
      categoryType: data.categoryType.present
          ? data.categoryType.value
          : this.categoryType,
      depth: data.depth.present ? data.depth.value : this.depth,
      icon: data.icon.present ? data.icon.value : this.icon,
      colorHex: data.colorHex.present ? data.colorHex.value : this.colorHex,
      isArchived:
          data.isArchived.present ? data.isArchived.value : this.isArchived,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      monthlyBudgetCapMinor: data.monthlyBudgetCapMinor.present
          ? data.monthlyBudgetCapMinor.value
          : this.monthlyBudgetCapMinor,
      budgetCapCurrency: data.budgetCapCurrency.present
          ? data.budgetCapCurrency.value
          : this.budgetCapCurrency,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CategoryRow(')
          ..write('id: $id, ')
          ..write('parentId: $parentId, ')
          ..write('name: $name, ')
          ..write('categoryType: $categoryType, ')
          ..write('depth: $depth, ')
          ..write('icon: $icon, ')
          ..write('colorHex: $colorHex, ')
          ..write('isArchived: $isArchived, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('monthlyBudgetCapMinor: $monthlyBudgetCapMinor, ')
          ..write('budgetCapCurrency: $budgetCapCurrency, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      parentId,
      name,
      categoryType,
      depth,
      icon,
      colorHex,
      isArchived,
      sortOrder,
      monthlyBudgetCapMinor,
      budgetCapCurrency,
      createdAt,
      updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CategoryRow &&
          other.id == this.id &&
          other.parentId == this.parentId &&
          other.name == this.name &&
          other.categoryType == this.categoryType &&
          other.depth == this.depth &&
          other.icon == this.icon &&
          other.colorHex == this.colorHex &&
          other.isArchived == this.isArchived &&
          other.sortOrder == this.sortOrder &&
          other.monthlyBudgetCapMinor == this.monthlyBudgetCapMinor &&
          other.budgetCapCurrency == this.budgetCapCurrency &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class CategoriesCompanion extends UpdateCompanion<CategoryRow> {
  final Value<String> id;
  final Value<String?> parentId;
  final Value<String> name;
  final Value<String> categoryType;
  final Value<int> depth;
  final Value<String?> icon;
  final Value<String?> colorHex;
  final Value<bool> isArchived;
  final Value<int> sortOrder;
  final Value<int?> monthlyBudgetCapMinor;
  final Value<String> budgetCapCurrency;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const CategoriesCompanion({
    this.id = const Value.absent(),
    this.parentId = const Value.absent(),
    this.name = const Value.absent(),
    this.categoryType = const Value.absent(),
    this.depth = const Value.absent(),
    this.icon = const Value.absent(),
    this.colorHex = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.monthlyBudgetCapMinor = const Value.absent(),
    this.budgetCapCurrency = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CategoriesCompanion.insert({
    required String id,
    this.parentId = const Value.absent(),
    required String name,
    required String categoryType,
    this.depth = const Value.absent(),
    this.icon = const Value.absent(),
    this.colorHex = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.monthlyBudgetCapMinor = const Value.absent(),
    this.budgetCapCurrency = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        name = Value(name),
        categoryType = Value(categoryType),
        createdAt = Value(createdAt),
        updatedAt = Value(updatedAt);
  static Insertable<CategoryRow> custom({
    Expression<String>? id,
    Expression<String>? parentId,
    Expression<String>? name,
    Expression<String>? categoryType,
    Expression<int>? depth,
    Expression<String>? icon,
    Expression<String>? colorHex,
    Expression<bool>? isArchived,
    Expression<int>? sortOrder,
    Expression<int>? monthlyBudgetCapMinor,
    Expression<String>? budgetCapCurrency,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (parentId != null) 'parent_id': parentId,
      if (name != null) 'name': name,
      if (categoryType != null) 'category_type': categoryType,
      if (depth != null) 'depth': depth,
      if (icon != null) 'icon': icon,
      if (colorHex != null) 'color_hex': colorHex,
      if (isArchived != null) 'is_archived': isArchived,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (monthlyBudgetCapMinor != null)
        'monthly_budget_cap': monthlyBudgetCapMinor,
      if (budgetCapCurrency != null) 'budget_cap_currency': budgetCapCurrency,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CategoriesCompanion copyWith(
      {Value<String>? id,
      Value<String?>? parentId,
      Value<String>? name,
      Value<String>? categoryType,
      Value<int>? depth,
      Value<String?>? icon,
      Value<String?>? colorHex,
      Value<bool>? isArchived,
      Value<int>? sortOrder,
      Value<int?>? monthlyBudgetCapMinor,
      Value<String>? budgetCapCurrency,
      Value<DateTime>? createdAt,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return CategoriesCompanion(
      id: id ?? this.id,
      parentId: parentId ?? this.parentId,
      name: name ?? this.name,
      categoryType: categoryType ?? this.categoryType,
      depth: depth ?? this.depth,
      icon: icon ?? this.icon,
      colorHex: colorHex ?? this.colorHex,
      isArchived: isArchived ?? this.isArchived,
      sortOrder: sortOrder ?? this.sortOrder,
      monthlyBudgetCapMinor:
          monthlyBudgetCapMinor ?? this.monthlyBudgetCapMinor,
      budgetCapCurrency: budgetCapCurrency ?? this.budgetCapCurrency,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (parentId.present) {
      map['parent_id'] = Variable<String>(parentId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (categoryType.present) {
      map['category_type'] = Variable<String>(categoryType.value);
    }
    if (depth.present) {
      map['depth'] = Variable<int>(depth.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (colorHex.present) {
      map['color_hex'] = Variable<String>(colorHex.value);
    }
    if (isArchived.present) {
      map['is_archived'] = Variable<bool>(isArchived.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (monthlyBudgetCapMinor.present) {
      map['monthly_budget_cap'] = Variable<int>(monthlyBudgetCapMinor.value);
    }
    if (budgetCapCurrency.present) {
      map['budget_cap_currency'] = Variable<String>(budgetCapCurrency.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
          $CategoriesTable.$convertercreatedAt.toSql(createdAt.value));
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
          $CategoriesTable.$converterupdatedAt.toSql(updatedAt.value));
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CategoriesCompanion(')
          ..write('id: $id, ')
          ..write('parentId: $parentId, ')
          ..write('name: $name, ')
          ..write('categoryType: $categoryType, ')
          ..write('depth: $depth, ')
          ..write('icon: $icon, ')
          ..write('colorHex: $colorHex, ')
          ..write('isArchived: $isArchived, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('monthlyBudgetCapMinor: $monthlyBudgetCapMinor, ')
          ..write('budgetCapCurrency: $budgetCapCurrency, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AssetsTable extends Assets with TableInfo<$AssetsTable, AssetRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AssetsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _tickerMeta = const VerificationMeta('ticker');
  @override
  late final GeneratedColumn<String> ticker = GeneratedColumn<String>(
      'ticker', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 32),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 120),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _assetClassMeta =
      const VerificationMeta('assetClass');
  @override
  late final GeneratedColumn<String> assetClass = GeneratedColumn<String>(
      'asset_class', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _currencyMeta =
      const VerificationMeta('currency');
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
      'currency', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 3, maxTextLength: 6),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _priceSourceMeta =
      const VerificationMeta('priceSource');
  @override
  late final GeneratedColumn<String> priceSource = GeneratedColumn<String>(
      'price_source', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _externalIdMeta =
      const VerificationMeta('externalId');
  @override
  late final GeneratedColumn<String> externalId = GeneratedColumn<String>(
      'external_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  late final GeneratedColumnWithTypeConverter<Decimal, String> lastPrice =
      GeneratedColumn<String>('last_price', aliasedName, false,
              type: DriftSqlType.string,
              requiredDuringInsert: false,
              defaultValue: Constant(Decimal.zero.toString()))
          .withConverter<Decimal>($AssetsTable.$converterlastPrice);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> lastPriceAt =
      GeneratedColumn<int>('last_price_at', aliasedName, true,
              type: DriftSqlType.int, requiredDuringInsert: false)
          .withConverter<DateTime?>($AssetsTable.$converterlastPriceAtn);
  static const VerificationMeta _isManualOverrideMeta =
      const VerificationMeta('isManualOverride');
  @override
  late final GeneratedColumn<bool> isManualOverride = GeneratedColumn<bool>(
      'is_manual_override', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("is_manual_override" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _unitLabelMeta =
      const VerificationMeta('unitLabel');
  @override
  late final GeneratedColumn<String> unitLabel = GeneratedColumn<String>(
      'unit_label', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _interestRateBpsMeta =
      const VerificationMeta('interestRateBps');
  @override
  late final GeneratedColumn<int> interestRateBps = GeneratedColumn<int>(
      'interest_rate_bps', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> maturityDate =
      GeneratedColumn<int>('maturity_date', aliasedName, true,
              type: DriftSqlType.int, requiredDuringInsert: false)
          .withConverter<DateTime?>($AssetsTable.$convertermaturityDaten);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>('created_at', aliasedName, false,
              type: DriftSqlType.int, requiredDuringInsert: true)
          .withConverter<DateTime>($AssetsTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>('updated_at', aliasedName, false,
              type: DriftSqlType.int, requiredDuringInsert: true)
          .withConverter<DateTime>($AssetsTable.$converterupdatedAt);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        ticker,
        name,
        assetClass,
        currency,
        priceSource,
        externalId,
        lastPrice,
        lastPriceAt,
        isManualOverride,
        unitLabel,
        interestRateBps,
        maturityDate,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'assets';
  @override
  VerificationContext validateIntegrity(Insertable<AssetRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('ticker')) {
      context.handle(_tickerMeta,
          ticker.isAcceptableOrUnknown(data['ticker']!, _tickerMeta));
    } else if (isInserting) {
      context.missing(_tickerMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('asset_class')) {
      context.handle(
          _assetClassMeta,
          assetClass.isAcceptableOrUnknown(
              data['asset_class']!, _assetClassMeta));
    } else if (isInserting) {
      context.missing(_assetClassMeta);
    }
    if (data.containsKey('currency')) {
      context.handle(_currencyMeta,
          currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta));
    } else if (isInserting) {
      context.missing(_currencyMeta);
    }
    if (data.containsKey('price_source')) {
      context.handle(
          _priceSourceMeta,
          priceSource.isAcceptableOrUnknown(
              data['price_source']!, _priceSourceMeta));
    } else if (isInserting) {
      context.missing(_priceSourceMeta);
    }
    if (data.containsKey('external_id')) {
      context.handle(
          _externalIdMeta,
          externalId.isAcceptableOrUnknown(
              data['external_id']!, _externalIdMeta));
    }
    if (data.containsKey('is_manual_override')) {
      context.handle(
          _isManualOverrideMeta,
          isManualOverride.isAcceptableOrUnknown(
              data['is_manual_override']!, _isManualOverrideMeta));
    }
    if (data.containsKey('unit_label')) {
      context.handle(_unitLabelMeta,
          unitLabel.isAcceptableOrUnknown(data['unit_label']!, _unitLabelMeta));
    }
    if (data.containsKey('interest_rate_bps')) {
      context.handle(
          _interestRateBpsMeta,
          interestRateBps.isAcceptableOrUnknown(
              data['interest_rate_bps']!, _interestRateBpsMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AssetRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AssetRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      ticker: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}ticker'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      assetClass: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}asset_class'])!,
      currency: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}currency'])!,
      priceSource: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}price_source'])!,
      externalId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}external_id']),
      lastPrice: $AssetsTable.$converterlastPrice.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_price'])!),
      lastPriceAt: $AssetsTable.$converterlastPriceAtn.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}last_price_at'])),
      isManualOverride: attachedDatabase.typeMapping.read(
          DriftSqlType.bool, data['${effectivePrefix}is_manual_override'])!,
      unitLabel: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}unit_label']),
      interestRateBps: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}interest_rate_bps']),
      maturityDate: $AssetsTable.$convertermaturityDaten.fromSql(
          attachedDatabase.typeMapping
              .read(DriftSqlType.int, data['${effectivePrefix}maturity_date'])),
      createdAt: $AssetsTable.$convertercreatedAt.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}created_at'])!),
      updatedAt: $AssetsTable.$converterupdatedAt.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!),
    );
  }

  @override
  $AssetsTable createAlias(String alias) {
    return $AssetsTable(attachedDatabase, alias);
  }

  static TypeConverter<Decimal, String> $converterlastPrice =
      const DecimalTextConverter();
  static TypeConverter<DateTime, int> $converterlastPriceAt =
      const EpochMillisConverter();
  static TypeConverter<DateTime?, int?> $converterlastPriceAtn =
      NullAwareTypeConverter.wrap($converterlastPriceAt);
  static TypeConverter<DateTime, int> $convertermaturityDate =
      const EpochMillisConverter();
  static TypeConverter<DateTime?, int?> $convertermaturityDaten =
      NullAwareTypeConverter.wrap($convertermaturityDate);
  static TypeConverter<DateTime, int> $convertercreatedAt =
      const EpochMillisConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const EpochMillisConverter();
}

class AssetRow extends DataClass implements Insertable<AssetRow> {
  final String id;
  final String ticker;
  final String name;

  /// One of: 'stock', 'etf', 'crypto', 'mutual_fund', 'bond', 'commodity', 'other'.
  final String assetClass;

  /// Quote currency of [lastPrice] (e.g., 'IDR', 'USD').
  final String currency;

  /// One of: 'yahoo', 'finnhub', 'twelve_data', 'eodhd', 'coingecko', 'manual'.
  final String priceSource;

  /// Provider-specific identifier (e.g., CoinGecko id `'bitcoin'`, Yahoo symbol `'BBCA.JK'`).
  final String? externalId;

  /// Latest cached unit price stored as exact Decimal TEXT.
  final Decimal lastPrice;

  /// Epoch millis when [lastPrice] was last updated (null if never priced).
  final DateTime? lastPriceAt;

  /// When true, automatic background sync skips overwriting this asset's price.
  final bool isManualOverride;

  /// Optional unit label override (e.g., `'g'`, `'oz'`, `'UP'`).
  final String? unitLabel;

  /// Optional annual interest rate in basis points (e.g., `450` = `4.50% p.a.`).
  final int? interestRateBps;

  /// Optional maturity date (UTC epoch millis) for fixed-term instruments.
  final DateTime? maturityDate;
  final DateTime createdAt;
  final DateTime updatedAt;
  const AssetRow(
      {required this.id,
      required this.ticker,
      required this.name,
      required this.assetClass,
      required this.currency,
      required this.priceSource,
      this.externalId,
      required this.lastPrice,
      this.lastPriceAt,
      required this.isManualOverride,
      this.unitLabel,
      this.interestRateBps,
      this.maturityDate,
      required this.createdAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['ticker'] = Variable<String>(ticker);
    map['name'] = Variable<String>(name);
    map['asset_class'] = Variable<String>(assetClass);
    map['currency'] = Variable<String>(currency);
    map['price_source'] = Variable<String>(priceSource);
    if (!nullToAbsent || externalId != null) {
      map['external_id'] = Variable<String>(externalId);
    }
    {
      map['last_price'] =
          Variable<String>($AssetsTable.$converterlastPrice.toSql(lastPrice));
    }
    if (!nullToAbsent || lastPriceAt != null) {
      map['last_price_at'] =
          Variable<int>($AssetsTable.$converterlastPriceAtn.toSql(lastPriceAt));
    }
    map['is_manual_override'] = Variable<bool>(isManualOverride);
    if (!nullToAbsent || unitLabel != null) {
      map['unit_label'] = Variable<String>(unitLabel);
    }
    if (!nullToAbsent || interestRateBps != null) {
      map['interest_rate_bps'] = Variable<int>(interestRateBps);
    }
    if (!nullToAbsent || maturityDate != null) {
      map['maturity_date'] = Variable<int>(
          $AssetsTable.$convertermaturityDaten.toSql(maturityDate));
    }
    {
      map['created_at'] =
          Variable<int>($AssetsTable.$convertercreatedAt.toSql(createdAt));
    }
    {
      map['updated_at'] =
          Variable<int>($AssetsTable.$converterupdatedAt.toSql(updatedAt));
    }
    return map;
  }

  AssetsCompanion toCompanion(bool nullToAbsent) {
    return AssetsCompanion(
      id: Value(id),
      ticker: Value(ticker),
      name: Value(name),
      assetClass: Value(assetClass),
      currency: Value(currency),
      priceSource: Value(priceSource),
      externalId: externalId == null && nullToAbsent
          ? const Value.absent()
          : Value(externalId),
      lastPrice: Value(lastPrice),
      lastPriceAt: lastPriceAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastPriceAt),
      isManualOverride: Value(isManualOverride),
      unitLabel: unitLabel == null && nullToAbsent
          ? const Value.absent()
          : Value(unitLabel),
      interestRateBps: interestRateBps == null && nullToAbsent
          ? const Value.absent()
          : Value(interestRateBps),
      maturityDate: maturityDate == null && nullToAbsent
          ? const Value.absent()
          : Value(maturityDate),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory AssetRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AssetRow(
      id: serializer.fromJson<String>(json['id']),
      ticker: serializer.fromJson<String>(json['ticker']),
      name: serializer.fromJson<String>(json['name']),
      assetClass: serializer.fromJson<String>(json['assetClass']),
      currency: serializer.fromJson<String>(json['currency']),
      priceSource: serializer.fromJson<String>(json['priceSource']),
      externalId: serializer.fromJson<String?>(json['externalId']),
      lastPrice: serializer.fromJson<Decimal>(json['lastPrice']),
      lastPriceAt: serializer.fromJson<DateTime?>(json['lastPriceAt']),
      isManualOverride: serializer.fromJson<bool>(json['isManualOverride']),
      unitLabel: serializer.fromJson<String?>(json['unitLabel']),
      interestRateBps: serializer.fromJson<int?>(json['interestRateBps']),
      maturityDate: serializer.fromJson<DateTime?>(json['maturityDate']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'ticker': serializer.toJson<String>(ticker),
      'name': serializer.toJson<String>(name),
      'assetClass': serializer.toJson<String>(assetClass),
      'currency': serializer.toJson<String>(currency),
      'priceSource': serializer.toJson<String>(priceSource),
      'externalId': serializer.toJson<String?>(externalId),
      'lastPrice': serializer.toJson<Decimal>(lastPrice),
      'lastPriceAt': serializer.toJson<DateTime?>(lastPriceAt),
      'isManualOverride': serializer.toJson<bool>(isManualOverride),
      'unitLabel': serializer.toJson<String?>(unitLabel),
      'interestRateBps': serializer.toJson<int?>(interestRateBps),
      'maturityDate': serializer.toJson<DateTime?>(maturityDate),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  AssetRow copyWith(
          {String? id,
          String? ticker,
          String? name,
          String? assetClass,
          String? currency,
          String? priceSource,
          Value<String?> externalId = const Value.absent(),
          Decimal? lastPrice,
          Value<DateTime?> lastPriceAt = const Value.absent(),
          bool? isManualOverride,
          Value<String?> unitLabel = const Value.absent(),
          Value<int?> interestRateBps = const Value.absent(),
          Value<DateTime?> maturityDate = const Value.absent(),
          DateTime? createdAt,
          DateTime? updatedAt}) =>
      AssetRow(
        id: id ?? this.id,
        ticker: ticker ?? this.ticker,
        name: name ?? this.name,
        assetClass: assetClass ?? this.assetClass,
        currency: currency ?? this.currency,
        priceSource: priceSource ?? this.priceSource,
        externalId: externalId.present ? externalId.value : this.externalId,
        lastPrice: lastPrice ?? this.lastPrice,
        lastPriceAt: lastPriceAt.present ? lastPriceAt.value : this.lastPriceAt,
        isManualOverride: isManualOverride ?? this.isManualOverride,
        unitLabel: unitLabel.present ? unitLabel.value : this.unitLabel,
        interestRateBps: interestRateBps.present
            ? interestRateBps.value
            : this.interestRateBps,
        maturityDate:
            maturityDate.present ? maturityDate.value : this.maturityDate,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  AssetRow copyWithCompanion(AssetsCompanion data) {
    return AssetRow(
      id: data.id.present ? data.id.value : this.id,
      ticker: data.ticker.present ? data.ticker.value : this.ticker,
      name: data.name.present ? data.name.value : this.name,
      assetClass:
          data.assetClass.present ? data.assetClass.value : this.assetClass,
      currency: data.currency.present ? data.currency.value : this.currency,
      priceSource:
          data.priceSource.present ? data.priceSource.value : this.priceSource,
      externalId:
          data.externalId.present ? data.externalId.value : this.externalId,
      lastPrice: data.lastPrice.present ? data.lastPrice.value : this.lastPrice,
      lastPriceAt:
          data.lastPriceAt.present ? data.lastPriceAt.value : this.lastPriceAt,
      isManualOverride: data.isManualOverride.present
          ? data.isManualOverride.value
          : this.isManualOverride,
      unitLabel: data.unitLabel.present ? data.unitLabel.value : this.unitLabel,
      interestRateBps: data.interestRateBps.present
          ? data.interestRateBps.value
          : this.interestRateBps,
      maturityDate: data.maturityDate.present
          ? data.maturityDate.value
          : this.maturityDate,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AssetRow(')
          ..write('id: $id, ')
          ..write('ticker: $ticker, ')
          ..write('name: $name, ')
          ..write('assetClass: $assetClass, ')
          ..write('currency: $currency, ')
          ..write('priceSource: $priceSource, ')
          ..write('externalId: $externalId, ')
          ..write('lastPrice: $lastPrice, ')
          ..write('lastPriceAt: $lastPriceAt, ')
          ..write('isManualOverride: $isManualOverride, ')
          ..write('unitLabel: $unitLabel, ')
          ..write('interestRateBps: $interestRateBps, ')
          ..write('maturityDate: $maturityDate, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      ticker,
      name,
      assetClass,
      currency,
      priceSource,
      externalId,
      lastPrice,
      lastPriceAt,
      isManualOverride,
      unitLabel,
      interestRateBps,
      maturityDate,
      createdAt,
      updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AssetRow &&
          other.id == this.id &&
          other.ticker == this.ticker &&
          other.name == this.name &&
          other.assetClass == this.assetClass &&
          other.currency == this.currency &&
          other.priceSource == this.priceSource &&
          other.externalId == this.externalId &&
          other.lastPrice == this.lastPrice &&
          other.lastPriceAt == this.lastPriceAt &&
          other.isManualOverride == this.isManualOverride &&
          other.unitLabel == this.unitLabel &&
          other.interestRateBps == this.interestRateBps &&
          other.maturityDate == this.maturityDate &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class AssetsCompanion extends UpdateCompanion<AssetRow> {
  final Value<String> id;
  final Value<String> ticker;
  final Value<String> name;
  final Value<String> assetClass;
  final Value<String> currency;
  final Value<String> priceSource;
  final Value<String?> externalId;
  final Value<Decimal> lastPrice;
  final Value<DateTime?> lastPriceAt;
  final Value<bool> isManualOverride;
  final Value<String?> unitLabel;
  final Value<int?> interestRateBps;
  final Value<DateTime?> maturityDate;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const AssetsCompanion({
    this.id = const Value.absent(),
    this.ticker = const Value.absent(),
    this.name = const Value.absent(),
    this.assetClass = const Value.absent(),
    this.currency = const Value.absent(),
    this.priceSource = const Value.absent(),
    this.externalId = const Value.absent(),
    this.lastPrice = const Value.absent(),
    this.lastPriceAt = const Value.absent(),
    this.isManualOverride = const Value.absent(),
    this.unitLabel = const Value.absent(),
    this.interestRateBps = const Value.absent(),
    this.maturityDate = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AssetsCompanion.insert({
    required String id,
    required String ticker,
    required String name,
    required String assetClass,
    required String currency,
    required String priceSource,
    this.externalId = const Value.absent(),
    this.lastPrice = const Value.absent(),
    this.lastPriceAt = const Value.absent(),
    this.isManualOverride = const Value.absent(),
    this.unitLabel = const Value.absent(),
    this.interestRateBps = const Value.absent(),
    this.maturityDate = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        ticker = Value(ticker),
        name = Value(name),
        assetClass = Value(assetClass),
        currency = Value(currency),
        priceSource = Value(priceSource),
        createdAt = Value(createdAt),
        updatedAt = Value(updatedAt);
  static Insertable<AssetRow> custom({
    Expression<String>? id,
    Expression<String>? ticker,
    Expression<String>? name,
    Expression<String>? assetClass,
    Expression<String>? currency,
    Expression<String>? priceSource,
    Expression<String>? externalId,
    Expression<String>? lastPrice,
    Expression<int>? lastPriceAt,
    Expression<bool>? isManualOverride,
    Expression<String>? unitLabel,
    Expression<int>? interestRateBps,
    Expression<int>? maturityDate,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ticker != null) 'ticker': ticker,
      if (name != null) 'name': name,
      if (assetClass != null) 'asset_class': assetClass,
      if (currency != null) 'currency': currency,
      if (priceSource != null) 'price_source': priceSource,
      if (externalId != null) 'external_id': externalId,
      if (lastPrice != null) 'last_price': lastPrice,
      if (lastPriceAt != null) 'last_price_at': lastPriceAt,
      if (isManualOverride != null) 'is_manual_override': isManualOverride,
      if (unitLabel != null) 'unit_label': unitLabel,
      if (interestRateBps != null) 'interest_rate_bps': interestRateBps,
      if (maturityDate != null) 'maturity_date': maturityDate,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AssetsCompanion copyWith(
      {Value<String>? id,
      Value<String>? ticker,
      Value<String>? name,
      Value<String>? assetClass,
      Value<String>? currency,
      Value<String>? priceSource,
      Value<String?>? externalId,
      Value<Decimal>? lastPrice,
      Value<DateTime?>? lastPriceAt,
      Value<bool>? isManualOverride,
      Value<String?>? unitLabel,
      Value<int?>? interestRateBps,
      Value<DateTime?>? maturityDate,
      Value<DateTime>? createdAt,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return AssetsCompanion(
      id: id ?? this.id,
      ticker: ticker ?? this.ticker,
      name: name ?? this.name,
      assetClass: assetClass ?? this.assetClass,
      currency: currency ?? this.currency,
      priceSource: priceSource ?? this.priceSource,
      externalId: externalId ?? this.externalId,
      lastPrice: lastPrice ?? this.lastPrice,
      lastPriceAt: lastPriceAt ?? this.lastPriceAt,
      isManualOverride: isManualOverride ?? this.isManualOverride,
      unitLabel: unitLabel ?? this.unitLabel,
      interestRateBps: interestRateBps ?? this.interestRateBps,
      maturityDate: maturityDate ?? this.maturityDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ticker.present) {
      map['ticker'] = Variable<String>(ticker.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (assetClass.present) {
      map['asset_class'] = Variable<String>(assetClass.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (priceSource.present) {
      map['price_source'] = Variable<String>(priceSource.value);
    }
    if (externalId.present) {
      map['external_id'] = Variable<String>(externalId.value);
    }
    if (lastPrice.present) {
      map['last_price'] = Variable<String>(
          $AssetsTable.$converterlastPrice.toSql(lastPrice.value));
    }
    if (lastPriceAt.present) {
      map['last_price_at'] = Variable<int>(
          $AssetsTable.$converterlastPriceAtn.toSql(lastPriceAt.value));
    }
    if (isManualOverride.present) {
      map['is_manual_override'] = Variable<bool>(isManualOverride.value);
    }
    if (unitLabel.present) {
      map['unit_label'] = Variable<String>(unitLabel.value);
    }
    if (interestRateBps.present) {
      map['interest_rate_bps'] = Variable<int>(interestRateBps.value);
    }
    if (maturityDate.present) {
      map['maturity_date'] = Variable<int>(
          $AssetsTable.$convertermaturityDaten.toSql(maturityDate.value));
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
          $AssetsTable.$convertercreatedAt.toSql(createdAt.value));
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
          $AssetsTable.$converterupdatedAt.toSql(updatedAt.value));
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AssetsCompanion(')
          ..write('id: $id, ')
          ..write('ticker: $ticker, ')
          ..write('name: $name, ')
          ..write('assetClass: $assetClass, ')
          ..write('currency: $currency, ')
          ..write('priceSource: $priceSource, ')
          ..write('externalId: $externalId, ')
          ..write('lastPrice: $lastPrice, ')
          ..write('lastPriceAt: $lastPriceAt, ')
          ..write('isManualOverride: $isManualOverride, ')
          ..write('unitLabel: $unitLabel, ')
          ..write('interestRateBps: $interestRateBps, ')
          ..write('maturityDate: $maturityDate, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TransactionsTable extends Transactions
    with TableInfo<$TransactionsTable, TransactionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransactionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _txTypeMeta = const VerificationMeta('txType');
  @override
  late final GeneratedColumn<String> txType = GeneratedColumn<String>(
      'tx_type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> occurredAt =
      GeneratedColumn<int>('occurred_at', aliasedName, false,
              type: DriftSqlType.int, requiredDuringInsert: true)
          .withConverter<DateTime>($TransactionsTable.$converteroccurredAt);
  static const VerificationMeta _descriptionMeta =
      const VerificationMeta('description');
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
      'description', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
      'note', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _baseCurrencyMeta =
      const VerificationMeta('baseCurrency');
  @override
  late final GeneratedColumn<String> baseCurrency = GeneratedColumn<String>(
      'base_currency', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 3, maxTextLength: 6),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _txCurrencyMeta =
      const VerificationMeta('txCurrency');
  @override
  late final GeneratedColumn<String> txCurrency = GeneratedColumn<String>(
      'tx_currency', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 3, maxTextLength: 6),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  @override
  late final GeneratedColumnWithTypeConverter<Decimal, String> fxRateToBase =
      GeneratedColumn<String>('fx_rate_to_base', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<Decimal>($TransactionsTable.$converterfxRateToBase);
  static const VerificationMeta _externalRefMeta =
      const VerificationMeta('externalRef');
  @override
  late final GeneratedColumn<String> externalRef = GeneratedColumn<String>(
      'external_ref', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>('created_at', aliasedName, false,
              type: DriftSqlType.int, requiredDuringInsert: true)
          .withConverter<DateTime>($TransactionsTable.$convertercreatedAt);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        txType,
        occurredAt,
        description,
        note,
        baseCurrency,
        txCurrency,
        fxRateToBase,
        externalRef,
        createdAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transactions';
  @override
  VerificationContext validateIntegrity(Insertable<TransactionRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('tx_type')) {
      context.handle(_txTypeMeta,
          txType.isAcceptableOrUnknown(data['tx_type']!, _txTypeMeta));
    } else if (isInserting) {
      context.missing(_txTypeMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
          _descriptionMeta,
          description.isAcceptableOrUnknown(
              data['description']!, _descriptionMeta));
    }
    if (data.containsKey('note')) {
      context.handle(
          _noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    if (data.containsKey('base_currency')) {
      context.handle(
          _baseCurrencyMeta,
          baseCurrency.isAcceptableOrUnknown(
              data['base_currency']!, _baseCurrencyMeta));
    } else if (isInserting) {
      context.missing(_baseCurrencyMeta);
    }
    if (data.containsKey('tx_currency')) {
      context.handle(
          _txCurrencyMeta,
          txCurrency.isAcceptableOrUnknown(
              data['tx_currency']!, _txCurrencyMeta));
    } else if (isInserting) {
      context.missing(_txCurrencyMeta);
    }
    if (data.containsKey('external_ref')) {
      context.handle(
          _externalRefMeta,
          externalRef.isAcceptableOrUnknown(
              data['external_ref']!, _externalRefMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TransactionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TransactionRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      txType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}tx_type'])!,
      occurredAt: $TransactionsTable.$converteroccurredAt.fromSql(
          attachedDatabase.typeMapping
              .read(DriftSqlType.int, data['${effectivePrefix}occurred_at'])!),
      description: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}description'])!,
      note: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}note']),
      baseCurrency: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}base_currency'])!,
      txCurrency: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}tx_currency'])!,
      fxRateToBase: $TransactionsTable.$converterfxRateToBase.fromSql(
          attachedDatabase.typeMapping.read(
              DriftSqlType.string, data['${effectivePrefix}fx_rate_to_base'])!),
      externalRef: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}external_ref']),
      createdAt: $TransactionsTable.$convertercreatedAt.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}created_at'])!),
    );
  }

  @override
  $TransactionsTable createAlias(String alias) {
    return $TransactionsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converteroccurredAt =
      const EpochMillisConverter();
  static TypeConverter<Decimal, String> $converterfxRateToBase =
      const DecimalTextConverter();
  static TypeConverter<DateTime, int> $convertercreatedAt =
      const EpochMillisConverter();
}

class TransactionRow extends DataClass implements Insertable<TransactionRow> {
  final String id;

  /// One of:
  /// 'deposit', 'withdrawal', 'account_transfer', 'category_reallocation',
  /// 'asset_buy', 'asset_sell', 'dividend', 'balance_adjustment'.
  final String txType;
  final DateTime occurredAt;
  final String description;
  final String? note;

  /// User base currency snapshot at transaction time (e.g., 'IDR').
  final String baseCurrency;

  /// Primary currency of this financial event.
  final String txCurrency;

  /// Historical FX rate (`1 txCurrency = fxRateToBase baseCurrency`) stored as
  /// exact Decimal TEXT.
  final Decimal fxRateToBase;
  final String? externalRef;
  final DateTime createdAt;
  const TransactionRow(
      {required this.id,
      required this.txType,
      required this.occurredAt,
      required this.description,
      this.note,
      required this.baseCurrency,
      required this.txCurrency,
      required this.fxRateToBase,
      this.externalRef,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['tx_type'] = Variable<String>(txType);
    {
      map['occurred_at'] = Variable<int>(
          $TransactionsTable.$converteroccurredAt.toSql(occurredAt));
    }
    map['description'] = Variable<String>(description);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['base_currency'] = Variable<String>(baseCurrency);
    map['tx_currency'] = Variable<String>(txCurrency);
    {
      map['fx_rate_to_base'] = Variable<String>(
          $TransactionsTable.$converterfxRateToBase.toSql(fxRateToBase));
    }
    if (!nullToAbsent || externalRef != null) {
      map['external_ref'] = Variable<String>(externalRef);
    }
    {
      map['created_at'] = Variable<int>(
          $TransactionsTable.$convertercreatedAt.toSql(createdAt));
    }
    return map;
  }

  TransactionsCompanion toCompanion(bool nullToAbsent) {
    return TransactionsCompanion(
      id: Value(id),
      txType: Value(txType),
      occurredAt: Value(occurredAt),
      description: Value(description),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      baseCurrency: Value(baseCurrency),
      txCurrency: Value(txCurrency),
      fxRateToBase: Value(fxRateToBase),
      externalRef: externalRef == null && nullToAbsent
          ? const Value.absent()
          : Value(externalRef),
      createdAt: Value(createdAt),
    );
  }

  factory TransactionRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TransactionRow(
      id: serializer.fromJson<String>(json['id']),
      txType: serializer.fromJson<String>(json['txType']),
      occurredAt: serializer.fromJson<DateTime>(json['occurredAt']),
      description: serializer.fromJson<String>(json['description']),
      note: serializer.fromJson<String?>(json['note']),
      baseCurrency: serializer.fromJson<String>(json['baseCurrency']),
      txCurrency: serializer.fromJson<String>(json['txCurrency']),
      fxRateToBase: serializer.fromJson<Decimal>(json['fxRateToBase']),
      externalRef: serializer.fromJson<String?>(json['externalRef']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'txType': serializer.toJson<String>(txType),
      'occurredAt': serializer.toJson<DateTime>(occurredAt),
      'description': serializer.toJson<String>(description),
      'note': serializer.toJson<String?>(note),
      'baseCurrency': serializer.toJson<String>(baseCurrency),
      'txCurrency': serializer.toJson<String>(txCurrency),
      'fxRateToBase': serializer.toJson<Decimal>(fxRateToBase),
      'externalRef': serializer.toJson<String?>(externalRef),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  TransactionRow copyWith(
          {String? id,
          String? txType,
          DateTime? occurredAt,
          String? description,
          Value<String?> note = const Value.absent(),
          String? baseCurrency,
          String? txCurrency,
          Decimal? fxRateToBase,
          Value<String?> externalRef = const Value.absent(),
          DateTime? createdAt}) =>
      TransactionRow(
        id: id ?? this.id,
        txType: txType ?? this.txType,
        occurredAt: occurredAt ?? this.occurredAt,
        description: description ?? this.description,
        note: note.present ? note.value : this.note,
        baseCurrency: baseCurrency ?? this.baseCurrency,
        txCurrency: txCurrency ?? this.txCurrency,
        fxRateToBase: fxRateToBase ?? this.fxRateToBase,
        externalRef: externalRef.present ? externalRef.value : this.externalRef,
        createdAt: createdAt ?? this.createdAt,
      );
  TransactionRow copyWithCompanion(TransactionsCompanion data) {
    return TransactionRow(
      id: data.id.present ? data.id.value : this.id,
      txType: data.txType.present ? data.txType.value : this.txType,
      occurredAt:
          data.occurredAt.present ? data.occurredAt.value : this.occurredAt,
      description:
          data.description.present ? data.description.value : this.description,
      note: data.note.present ? data.note.value : this.note,
      baseCurrency: data.baseCurrency.present
          ? data.baseCurrency.value
          : this.baseCurrency,
      txCurrency:
          data.txCurrency.present ? data.txCurrency.value : this.txCurrency,
      fxRateToBase: data.fxRateToBase.present
          ? data.fxRateToBase.value
          : this.fxRateToBase,
      externalRef:
          data.externalRef.present ? data.externalRef.value : this.externalRef,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TransactionRow(')
          ..write('id: $id, ')
          ..write('txType: $txType, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('description: $description, ')
          ..write('note: $note, ')
          ..write('baseCurrency: $baseCurrency, ')
          ..write('txCurrency: $txCurrency, ')
          ..write('fxRateToBase: $fxRateToBase, ')
          ..write('externalRef: $externalRef, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, txType, occurredAt, description, note,
      baseCurrency, txCurrency, fxRateToBase, externalRef, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TransactionRow &&
          other.id == this.id &&
          other.txType == this.txType &&
          other.occurredAt == this.occurredAt &&
          other.description == this.description &&
          other.note == this.note &&
          other.baseCurrency == this.baseCurrency &&
          other.txCurrency == this.txCurrency &&
          other.fxRateToBase == this.fxRateToBase &&
          other.externalRef == this.externalRef &&
          other.createdAt == this.createdAt);
}

class TransactionsCompanion extends UpdateCompanion<TransactionRow> {
  final Value<String> id;
  final Value<String> txType;
  final Value<DateTime> occurredAt;
  final Value<String> description;
  final Value<String?> note;
  final Value<String> baseCurrency;
  final Value<String> txCurrency;
  final Value<Decimal> fxRateToBase;
  final Value<String?> externalRef;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const TransactionsCompanion({
    this.id = const Value.absent(),
    this.txType = const Value.absent(),
    this.occurredAt = const Value.absent(),
    this.description = const Value.absent(),
    this.note = const Value.absent(),
    this.baseCurrency = const Value.absent(),
    this.txCurrency = const Value.absent(),
    this.fxRateToBase = const Value.absent(),
    this.externalRef = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TransactionsCompanion.insert({
    required String id,
    required String txType,
    required DateTime occurredAt,
    this.description = const Value.absent(),
    this.note = const Value.absent(),
    required String baseCurrency,
    required String txCurrency,
    required Decimal fxRateToBase,
    this.externalRef = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        txType = Value(txType),
        occurredAt = Value(occurredAt),
        baseCurrency = Value(baseCurrency),
        txCurrency = Value(txCurrency),
        fxRateToBase = Value(fxRateToBase),
        createdAt = Value(createdAt);
  static Insertable<TransactionRow> custom({
    Expression<String>? id,
    Expression<String>? txType,
    Expression<int>? occurredAt,
    Expression<String>? description,
    Expression<String>? note,
    Expression<String>? baseCurrency,
    Expression<String>? txCurrency,
    Expression<String>? fxRateToBase,
    Expression<String>? externalRef,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (txType != null) 'tx_type': txType,
      if (occurredAt != null) 'occurred_at': occurredAt,
      if (description != null) 'description': description,
      if (note != null) 'note': note,
      if (baseCurrency != null) 'base_currency': baseCurrency,
      if (txCurrency != null) 'tx_currency': txCurrency,
      if (fxRateToBase != null) 'fx_rate_to_base': fxRateToBase,
      if (externalRef != null) 'external_ref': externalRef,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TransactionsCompanion copyWith(
      {Value<String>? id,
      Value<String>? txType,
      Value<DateTime>? occurredAt,
      Value<String>? description,
      Value<String?>? note,
      Value<String>? baseCurrency,
      Value<String>? txCurrency,
      Value<Decimal>? fxRateToBase,
      Value<String?>? externalRef,
      Value<DateTime>? createdAt,
      Value<int>? rowid}) {
    return TransactionsCompanion(
      id: id ?? this.id,
      txType: txType ?? this.txType,
      occurredAt: occurredAt ?? this.occurredAt,
      description: description ?? this.description,
      note: note ?? this.note,
      baseCurrency: baseCurrency ?? this.baseCurrency,
      txCurrency: txCurrency ?? this.txCurrency,
      fxRateToBase: fxRateToBase ?? this.fxRateToBase,
      externalRef: externalRef ?? this.externalRef,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (txType.present) {
      map['tx_type'] = Variable<String>(txType.value);
    }
    if (occurredAt.present) {
      map['occurred_at'] = Variable<int>(
          $TransactionsTable.$converteroccurredAt.toSql(occurredAt.value));
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (baseCurrency.present) {
      map['base_currency'] = Variable<String>(baseCurrency.value);
    }
    if (txCurrency.present) {
      map['tx_currency'] = Variable<String>(txCurrency.value);
    }
    if (fxRateToBase.present) {
      map['fx_rate_to_base'] = Variable<String>(
          $TransactionsTable.$converterfxRateToBase.toSql(fxRateToBase.value));
    }
    if (externalRef.present) {
      map['external_ref'] = Variable<String>(externalRef.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
          $TransactionsTable.$convertercreatedAt.toSql(createdAt.value));
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransactionsCompanion(')
          ..write('id: $id, ')
          ..write('txType: $txType, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('description: $description, ')
          ..write('note: $note, ')
          ..write('baseCurrency: $baseCurrency, ')
          ..write('txCurrency: $txCurrency, ')
          ..write('fxRateToBase: $fxRateToBase, ')
          ..write('externalRef: $externalRef, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LedgerEntriesTable extends LedgerEntries
    with TableInfo<$LedgerEntriesTable, LedgerEntryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LedgerEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _transactionIdMeta =
      const VerificationMeta('transactionId');
  @override
  late final GeneratedColumn<String> transactionId = GeneratedColumn<String>(
      'transaction_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _accountIdMeta =
      const VerificationMeta('accountId');
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
      'account_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _categoryIdMeta =
      const VerificationMeta('categoryId');
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
      'category_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _entryRoleMeta =
      const VerificationMeta('entryRole');
  @override
  late final GeneratedColumn<String> entryRole = GeneratedColumn<String>(
      'entry_role', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _amountMinorMeta =
      const VerificationMeta('amountMinor');
  @override
  late final GeneratedColumn<int> amountMinor = GeneratedColumn<int>(
      'amount_minor', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _currencyMeta =
      const VerificationMeta('currency');
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
      'currency', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 3, maxTextLength: 6),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  @override
  late final GeneratedColumnWithTypeConverter<Decimal, String> fxRateToBase =
      GeneratedColumn<String>('fx_rate_to_base', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<Decimal>($LedgerEntriesTable.$converterfxRateToBase);
  static const VerificationMeta _memoMeta = const VerificationMeta('memo');
  @override
  late final GeneratedColumn<String> memo = GeneratedColumn<String>(
      'memo', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>('created_at', aliasedName, false,
              type: DriftSqlType.int, requiredDuringInsert: true)
          .withConverter<DateTime>($LedgerEntriesTable.$convertercreatedAt);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        transactionId,
        accountId,
        categoryId,
        entryRole,
        amountMinor,
        currency,
        fxRateToBase,
        memo,
        createdAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'ledger_entries';
  @override
  VerificationContext validateIntegrity(Insertable<LedgerEntryRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('transaction_id')) {
      context.handle(
          _transactionIdMeta,
          transactionId.isAcceptableOrUnknown(
              data['transaction_id']!, _transactionIdMeta));
    } else if (isInserting) {
      context.missing(_transactionIdMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(_accountIdMeta,
          accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta));
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
          _categoryIdMeta,
          categoryId.isAcceptableOrUnknown(
              data['category_id']!, _categoryIdMeta));
    }
    if (data.containsKey('entry_role')) {
      context.handle(_entryRoleMeta,
          entryRole.isAcceptableOrUnknown(data['entry_role']!, _entryRoleMeta));
    } else if (isInserting) {
      context.missing(_entryRoleMeta);
    }
    if (data.containsKey('amount_minor')) {
      context.handle(
          _amountMinorMeta,
          amountMinor.isAcceptableOrUnknown(
              data['amount_minor']!, _amountMinorMeta));
    } else if (isInserting) {
      context.missing(_amountMinorMeta);
    }
    if (data.containsKey('currency')) {
      context.handle(_currencyMeta,
          currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta));
    } else if (isInserting) {
      context.missing(_currencyMeta);
    }
    if (data.containsKey('memo')) {
      context.handle(
          _memoMeta, memo.isAcceptableOrUnknown(data['memo']!, _memoMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LedgerEntryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LedgerEntryRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      transactionId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}transaction_id'])!,
      accountId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}account_id'])!,
      categoryId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}category_id']),
      entryRole: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}entry_role'])!,
      amountMinor: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}amount_minor'])!,
      currency: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}currency'])!,
      fxRateToBase: $LedgerEntriesTable.$converterfxRateToBase.fromSql(
          attachedDatabase.typeMapping.read(
              DriftSqlType.string, data['${effectivePrefix}fx_rate_to_base'])!),
      memo: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}memo']),
      createdAt: $LedgerEntriesTable.$convertercreatedAt.fromSql(
          attachedDatabase.typeMapping
              .read(DriftSqlType.int, data['${effectivePrefix}created_at'])!),
    );
  }

  @override
  $LedgerEntriesTable createAlias(String alias) {
    return $LedgerEntriesTable(attachedDatabase, alias);
  }

  static TypeConverter<Decimal, String> $converterfxRateToBase =
      const DecimalTextConverter();
  static TypeConverter<DateTime, int> $convertercreatedAt =
      const EpochMillisConverter();
}

class LedgerEntryRow extends DataClass implements Insertable<LedgerEntryRow> {
  final String id;
  final String transactionId;
  final String accountId;

  /// Optional category assignment (`NULL` for account-only inflows, neutral
  /// transfers, account-level reconciliations, or uncategorized rows).
  final String? categoryId;

  /// Semantic leg role for strict double-entry validation and reporting.
  final String entryRole;

  /// Signed cash delta in minor units of [currency] (non-zero).
  final int amountMinor;

  /// Must match the referenced account's native currency (enforced by trigger).
  final String currency;

  /// Historical FX rate (`1 currency = fxRateToBase baseCurrency`) at event time.
  final Decimal fxRateToBase;
  final String? memo;
  final DateTime createdAt;
  const LedgerEntryRow(
      {required this.id,
      required this.transactionId,
      required this.accountId,
      this.categoryId,
      required this.entryRole,
      required this.amountMinor,
      required this.currency,
      required this.fxRateToBase,
      this.memo,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['transaction_id'] = Variable<String>(transactionId);
    map['account_id'] = Variable<String>(accountId);
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    map['entry_role'] = Variable<String>(entryRole);
    map['amount_minor'] = Variable<int>(amountMinor);
    map['currency'] = Variable<String>(currency);
    {
      map['fx_rate_to_base'] = Variable<String>(
          $LedgerEntriesTable.$converterfxRateToBase.toSql(fxRateToBase));
    }
    if (!nullToAbsent || memo != null) {
      map['memo'] = Variable<String>(memo);
    }
    {
      map['created_at'] = Variable<int>(
          $LedgerEntriesTable.$convertercreatedAt.toSql(createdAt));
    }
    return map;
  }

  LedgerEntriesCompanion toCompanion(bool nullToAbsent) {
    return LedgerEntriesCompanion(
      id: Value(id),
      transactionId: Value(transactionId),
      accountId: Value(accountId),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      entryRole: Value(entryRole),
      amountMinor: Value(amountMinor),
      currency: Value(currency),
      fxRateToBase: Value(fxRateToBase),
      memo: memo == null && nullToAbsent ? const Value.absent() : Value(memo),
      createdAt: Value(createdAt),
    );
  }

  factory LedgerEntryRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LedgerEntryRow(
      id: serializer.fromJson<String>(json['id']),
      transactionId: serializer.fromJson<String>(json['transactionId']),
      accountId: serializer.fromJson<String>(json['accountId']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      entryRole: serializer.fromJson<String>(json['entryRole']),
      amountMinor: serializer.fromJson<int>(json['amountMinor']),
      currency: serializer.fromJson<String>(json['currency']),
      fxRateToBase: serializer.fromJson<Decimal>(json['fxRateToBase']),
      memo: serializer.fromJson<String?>(json['memo']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'transactionId': serializer.toJson<String>(transactionId),
      'accountId': serializer.toJson<String>(accountId),
      'categoryId': serializer.toJson<String?>(categoryId),
      'entryRole': serializer.toJson<String>(entryRole),
      'amountMinor': serializer.toJson<int>(amountMinor),
      'currency': serializer.toJson<String>(currency),
      'fxRateToBase': serializer.toJson<Decimal>(fxRateToBase),
      'memo': serializer.toJson<String?>(memo),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  LedgerEntryRow copyWith(
          {String? id,
          String? transactionId,
          String? accountId,
          Value<String?> categoryId = const Value.absent(),
          String? entryRole,
          int? amountMinor,
          String? currency,
          Decimal? fxRateToBase,
          Value<String?> memo = const Value.absent(),
          DateTime? createdAt}) =>
      LedgerEntryRow(
        id: id ?? this.id,
        transactionId: transactionId ?? this.transactionId,
        accountId: accountId ?? this.accountId,
        categoryId: categoryId.present ? categoryId.value : this.categoryId,
        entryRole: entryRole ?? this.entryRole,
        amountMinor: amountMinor ?? this.amountMinor,
        currency: currency ?? this.currency,
        fxRateToBase: fxRateToBase ?? this.fxRateToBase,
        memo: memo.present ? memo.value : this.memo,
        createdAt: createdAt ?? this.createdAt,
      );
  LedgerEntryRow copyWithCompanion(LedgerEntriesCompanion data) {
    return LedgerEntryRow(
      id: data.id.present ? data.id.value : this.id,
      transactionId: data.transactionId.present
          ? data.transactionId.value
          : this.transactionId,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      categoryId:
          data.categoryId.present ? data.categoryId.value : this.categoryId,
      entryRole: data.entryRole.present ? data.entryRole.value : this.entryRole,
      amountMinor:
          data.amountMinor.present ? data.amountMinor.value : this.amountMinor,
      currency: data.currency.present ? data.currency.value : this.currency,
      fxRateToBase: data.fxRateToBase.present
          ? data.fxRateToBase.value
          : this.fxRateToBase,
      memo: data.memo.present ? data.memo.value : this.memo,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LedgerEntryRow(')
          ..write('id: $id, ')
          ..write('transactionId: $transactionId, ')
          ..write('accountId: $accountId, ')
          ..write('categoryId: $categoryId, ')
          ..write('entryRole: $entryRole, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('currency: $currency, ')
          ..write('fxRateToBase: $fxRateToBase, ')
          ..write('memo: $memo, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, transactionId, accountId, categoryId,
      entryRole, amountMinor, currency, fxRateToBase, memo, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LedgerEntryRow &&
          other.id == this.id &&
          other.transactionId == this.transactionId &&
          other.accountId == this.accountId &&
          other.categoryId == this.categoryId &&
          other.entryRole == this.entryRole &&
          other.amountMinor == this.amountMinor &&
          other.currency == this.currency &&
          other.fxRateToBase == this.fxRateToBase &&
          other.memo == this.memo &&
          other.createdAt == this.createdAt);
}

class LedgerEntriesCompanion extends UpdateCompanion<LedgerEntryRow> {
  final Value<String> id;
  final Value<String> transactionId;
  final Value<String> accountId;
  final Value<String?> categoryId;
  final Value<String> entryRole;
  final Value<int> amountMinor;
  final Value<String> currency;
  final Value<Decimal> fxRateToBase;
  final Value<String?> memo;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const LedgerEntriesCompanion({
    this.id = const Value.absent(),
    this.transactionId = const Value.absent(),
    this.accountId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.entryRole = const Value.absent(),
    this.amountMinor = const Value.absent(),
    this.currency = const Value.absent(),
    this.fxRateToBase = const Value.absent(),
    this.memo = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LedgerEntriesCompanion.insert({
    required String id,
    required String transactionId,
    required String accountId,
    this.categoryId = const Value.absent(),
    required String entryRole,
    required int amountMinor,
    required String currency,
    required Decimal fxRateToBase,
    this.memo = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        transactionId = Value(transactionId),
        accountId = Value(accountId),
        entryRole = Value(entryRole),
        amountMinor = Value(amountMinor),
        currency = Value(currency),
        fxRateToBase = Value(fxRateToBase),
        createdAt = Value(createdAt);
  static Insertable<LedgerEntryRow> custom({
    Expression<String>? id,
    Expression<String>? transactionId,
    Expression<String>? accountId,
    Expression<String>? categoryId,
    Expression<String>? entryRole,
    Expression<int>? amountMinor,
    Expression<String>? currency,
    Expression<String>? fxRateToBase,
    Expression<String>? memo,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (transactionId != null) 'transaction_id': transactionId,
      if (accountId != null) 'account_id': accountId,
      if (categoryId != null) 'category_id': categoryId,
      if (entryRole != null) 'entry_role': entryRole,
      if (amountMinor != null) 'amount_minor': amountMinor,
      if (currency != null) 'currency': currency,
      if (fxRateToBase != null) 'fx_rate_to_base': fxRateToBase,
      if (memo != null) 'memo': memo,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LedgerEntriesCompanion copyWith(
      {Value<String>? id,
      Value<String>? transactionId,
      Value<String>? accountId,
      Value<String?>? categoryId,
      Value<String>? entryRole,
      Value<int>? amountMinor,
      Value<String>? currency,
      Value<Decimal>? fxRateToBase,
      Value<String?>? memo,
      Value<DateTime>? createdAt,
      Value<int>? rowid}) {
    return LedgerEntriesCompanion(
      id: id ?? this.id,
      transactionId: transactionId ?? this.transactionId,
      accountId: accountId ?? this.accountId,
      categoryId: categoryId ?? this.categoryId,
      entryRole: entryRole ?? this.entryRole,
      amountMinor: amountMinor ?? this.amountMinor,
      currency: currency ?? this.currency,
      fxRateToBase: fxRateToBase ?? this.fxRateToBase,
      memo: memo ?? this.memo,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (transactionId.present) {
      map['transaction_id'] = Variable<String>(transactionId.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (entryRole.present) {
      map['entry_role'] = Variable<String>(entryRole.value);
    }
    if (amountMinor.present) {
      map['amount_minor'] = Variable<int>(amountMinor.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (fxRateToBase.present) {
      map['fx_rate_to_base'] = Variable<String>(
          $LedgerEntriesTable.$converterfxRateToBase.toSql(fxRateToBase.value));
    }
    if (memo.present) {
      map['memo'] = Variable<String>(memo.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
          $LedgerEntriesTable.$convertercreatedAt.toSql(createdAt.value));
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LedgerEntriesCompanion(')
          ..write('id: $id, ')
          ..write('transactionId: $transactionId, ')
          ..write('accountId: $accountId, ')
          ..write('categoryId: $categoryId, ')
          ..write('entryRole: $entryRole, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('currency: $currency, ')
          ..write('fxRateToBase: $fxRateToBase, ')
          ..write('memo: $memo, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AssetLotsOrPositionsTable extends AssetLotsOrPositions
    with TableInfo<$AssetLotsOrPositionsTable, AssetPositionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AssetLotsOrPositionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _accountIdMeta =
      const VerificationMeta('accountId');
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
      'account_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _categoryIdMeta =
      const VerificationMeta('categoryId');
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
      'category_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _assetIdMeta =
      const VerificationMeta('assetId');
  @override
  late final GeneratedColumn<String> assetId = GeneratedColumn<String>(
      'asset_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  late final GeneratedColumnWithTypeConverter<Decimal, String> unitsHeld =
      GeneratedColumn<String>('units_held', aliasedName, false,
              type: DriftSqlType.string,
              requiredDuringInsert: false,
              defaultValue: Constant(Decimal.zero.toString()))
          .withConverter<Decimal>(
              $AssetLotsOrPositionsTable.$converterunitsHeld);
  static const VerificationMeta _totalCostBasisMinorMeta =
      const VerificationMeta('totalCostBasisMinor');
  @override
  late final GeneratedColumn<int> totalCostBasisMinor = GeneratedColumn<int>(
      'total_cost_basis_minor', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _realizedPlMinorMeta =
      const VerificationMeta('realizedPlMinor');
  @override
  late final GeneratedColumn<int> realizedPlMinor = GeneratedColumn<int>(
      'realized_pl_minor', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _totalDividendsMinorMeta =
      const VerificationMeta('totalDividendsMinor');
  @override
  late final GeneratedColumn<int> totalDividendsMinor = GeneratedColumn<int>(
      'total_dividends_minor', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _currencyMeta =
      const VerificationMeta('currency');
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
      'currency', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 3, maxTextLength: 6),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>('updated_at', aliasedName, false,
              type: DriftSqlType.int, requiredDuringInsert: true)
          .withConverter<DateTime>(
              $AssetLotsOrPositionsTable.$converterupdatedAt);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        accountId,
        categoryId,
        assetId,
        unitsHeld,
        totalCostBasisMinor,
        realizedPlMinor,
        totalDividendsMinor,
        currency,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'asset_lots_or_positions';
  @override
  VerificationContext validateIntegrity(Insertable<AssetPositionRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(_accountIdMeta,
          accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta));
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
          _categoryIdMeta,
          categoryId.isAcceptableOrUnknown(
              data['category_id']!, _categoryIdMeta));
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    if (data.containsKey('asset_id')) {
      context.handle(_assetIdMeta,
          assetId.isAcceptableOrUnknown(data['asset_id']!, _assetIdMeta));
    } else if (isInserting) {
      context.missing(_assetIdMeta);
    }
    if (data.containsKey('total_cost_basis_minor')) {
      context.handle(
          _totalCostBasisMinorMeta,
          totalCostBasisMinor.isAcceptableOrUnknown(
              data['total_cost_basis_minor']!, _totalCostBasisMinorMeta));
    }
    if (data.containsKey('realized_pl_minor')) {
      context.handle(
          _realizedPlMinorMeta,
          realizedPlMinor.isAcceptableOrUnknown(
              data['realized_pl_minor']!, _realizedPlMinorMeta));
    }
    if (data.containsKey('total_dividends_minor')) {
      context.handle(
          _totalDividendsMinorMeta,
          totalDividendsMinor.isAcceptableOrUnknown(
              data['total_dividends_minor']!, _totalDividendsMinorMeta));
    }
    if (data.containsKey('currency')) {
      context.handle(_currencyMeta,
          currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta));
    } else if (isInserting) {
      context.missing(_currencyMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AssetPositionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AssetPositionRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      accountId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}account_id'])!,
      categoryId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}category_id'])!,
      assetId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}asset_id'])!,
      unitsHeld: $AssetLotsOrPositionsTable.$converterunitsHeld.fromSql(
          attachedDatabase.typeMapping.read(
              DriftSqlType.string, data['${effectivePrefix}units_held'])!),
      totalCostBasisMinor: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}total_cost_basis_minor'])!,
      realizedPlMinor: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}realized_pl_minor'])!,
      totalDividendsMinor: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}total_dividends_minor'])!,
      currency: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}currency'])!,
      updatedAt: $AssetLotsOrPositionsTable.$converterupdatedAt.fromSql(
          attachedDatabase.typeMapping
              .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!),
    );
  }

  @override
  $AssetLotsOrPositionsTable createAlias(String alias) {
    return $AssetLotsOrPositionsTable(attachedDatabase, alias);
  }

  static TypeConverter<Decimal, String> $converterunitsHeld =
      const DecimalTextConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const EpochMillisConverter();
}

class AssetPositionRow extends DataClass
    implements Insertable<AssetPositionRow> {
  final String id;
  final String accountId;
  final String categoryId;
  final String assetId;

  /// Fractional quantity currently held, stored as exact Decimal TEXT.
  final Decimal unitsHeld;

  /// Total remaining cost basis (including buy fees) in [currency] minor units.
  final int totalCostBasisMinor;

  /// Cumulative realized P/L locked in from historical sells in [currency] minor units.
  final int realizedPlMinor;

  /// Cumulative dividend/yield cash received for this position in [currency] minor units.
  final int totalDividendsMinor;

  /// Must match the account's native currency (enforced by SQLite trigger).
  final String currency;
  final DateTime updatedAt;
  const AssetPositionRow(
      {required this.id,
      required this.accountId,
      required this.categoryId,
      required this.assetId,
      required this.unitsHeld,
      required this.totalCostBasisMinor,
      required this.realizedPlMinor,
      required this.totalDividendsMinor,
      required this.currency,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['account_id'] = Variable<String>(accountId);
    map['category_id'] = Variable<String>(categoryId);
    map['asset_id'] = Variable<String>(assetId);
    {
      map['units_held'] = Variable<String>(
          $AssetLotsOrPositionsTable.$converterunitsHeld.toSql(unitsHeld));
    }
    map['total_cost_basis_minor'] = Variable<int>(totalCostBasisMinor);
    map['realized_pl_minor'] = Variable<int>(realizedPlMinor);
    map['total_dividends_minor'] = Variable<int>(totalDividendsMinor);
    map['currency'] = Variable<String>(currency);
    {
      map['updated_at'] = Variable<int>(
          $AssetLotsOrPositionsTable.$converterupdatedAt.toSql(updatedAt));
    }
    return map;
  }

  AssetLotsOrPositionsCompanion toCompanion(bool nullToAbsent) {
    return AssetLotsOrPositionsCompanion(
      id: Value(id),
      accountId: Value(accountId),
      categoryId: Value(categoryId),
      assetId: Value(assetId),
      unitsHeld: Value(unitsHeld),
      totalCostBasisMinor: Value(totalCostBasisMinor),
      realizedPlMinor: Value(realizedPlMinor),
      totalDividendsMinor: Value(totalDividendsMinor),
      currency: Value(currency),
      updatedAt: Value(updatedAt),
    );
  }

  factory AssetPositionRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AssetPositionRow(
      id: serializer.fromJson<String>(json['id']),
      accountId: serializer.fromJson<String>(json['accountId']),
      categoryId: serializer.fromJson<String>(json['categoryId']),
      assetId: serializer.fromJson<String>(json['assetId']),
      unitsHeld: serializer.fromJson<Decimal>(json['unitsHeld']),
      totalCostBasisMinor:
          serializer.fromJson<int>(json['totalCostBasisMinor']),
      realizedPlMinor: serializer.fromJson<int>(json['realizedPlMinor']),
      totalDividendsMinor:
          serializer.fromJson<int>(json['totalDividendsMinor']),
      currency: serializer.fromJson<String>(json['currency']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'accountId': serializer.toJson<String>(accountId),
      'categoryId': serializer.toJson<String>(categoryId),
      'assetId': serializer.toJson<String>(assetId),
      'unitsHeld': serializer.toJson<Decimal>(unitsHeld),
      'totalCostBasisMinor': serializer.toJson<int>(totalCostBasisMinor),
      'realizedPlMinor': serializer.toJson<int>(realizedPlMinor),
      'totalDividendsMinor': serializer.toJson<int>(totalDividendsMinor),
      'currency': serializer.toJson<String>(currency),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  AssetPositionRow copyWith(
          {String? id,
          String? accountId,
          String? categoryId,
          String? assetId,
          Decimal? unitsHeld,
          int? totalCostBasisMinor,
          int? realizedPlMinor,
          int? totalDividendsMinor,
          String? currency,
          DateTime? updatedAt}) =>
      AssetPositionRow(
        id: id ?? this.id,
        accountId: accountId ?? this.accountId,
        categoryId: categoryId ?? this.categoryId,
        assetId: assetId ?? this.assetId,
        unitsHeld: unitsHeld ?? this.unitsHeld,
        totalCostBasisMinor: totalCostBasisMinor ?? this.totalCostBasisMinor,
        realizedPlMinor: realizedPlMinor ?? this.realizedPlMinor,
        totalDividendsMinor: totalDividendsMinor ?? this.totalDividendsMinor,
        currency: currency ?? this.currency,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  AssetPositionRow copyWithCompanion(AssetLotsOrPositionsCompanion data) {
    return AssetPositionRow(
      id: data.id.present ? data.id.value : this.id,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      categoryId:
          data.categoryId.present ? data.categoryId.value : this.categoryId,
      assetId: data.assetId.present ? data.assetId.value : this.assetId,
      unitsHeld: data.unitsHeld.present ? data.unitsHeld.value : this.unitsHeld,
      totalCostBasisMinor: data.totalCostBasisMinor.present
          ? data.totalCostBasisMinor.value
          : this.totalCostBasisMinor,
      realizedPlMinor: data.realizedPlMinor.present
          ? data.realizedPlMinor.value
          : this.realizedPlMinor,
      totalDividendsMinor: data.totalDividendsMinor.present
          ? data.totalDividendsMinor.value
          : this.totalDividendsMinor,
      currency: data.currency.present ? data.currency.value : this.currency,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AssetPositionRow(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('categoryId: $categoryId, ')
          ..write('assetId: $assetId, ')
          ..write('unitsHeld: $unitsHeld, ')
          ..write('totalCostBasisMinor: $totalCostBasisMinor, ')
          ..write('realizedPlMinor: $realizedPlMinor, ')
          ..write('totalDividendsMinor: $totalDividendsMinor, ')
          ..write('currency: $currency, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      accountId,
      categoryId,
      assetId,
      unitsHeld,
      totalCostBasisMinor,
      realizedPlMinor,
      totalDividendsMinor,
      currency,
      updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AssetPositionRow &&
          other.id == this.id &&
          other.accountId == this.accountId &&
          other.categoryId == this.categoryId &&
          other.assetId == this.assetId &&
          other.unitsHeld == this.unitsHeld &&
          other.totalCostBasisMinor == this.totalCostBasisMinor &&
          other.realizedPlMinor == this.realizedPlMinor &&
          other.totalDividendsMinor == this.totalDividendsMinor &&
          other.currency == this.currency &&
          other.updatedAt == this.updatedAt);
}

class AssetLotsOrPositionsCompanion extends UpdateCompanion<AssetPositionRow> {
  final Value<String> id;
  final Value<String> accountId;
  final Value<String> categoryId;
  final Value<String> assetId;
  final Value<Decimal> unitsHeld;
  final Value<int> totalCostBasisMinor;
  final Value<int> realizedPlMinor;
  final Value<int> totalDividendsMinor;
  final Value<String> currency;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const AssetLotsOrPositionsCompanion({
    this.id = const Value.absent(),
    this.accountId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.assetId = const Value.absent(),
    this.unitsHeld = const Value.absent(),
    this.totalCostBasisMinor = const Value.absent(),
    this.realizedPlMinor = const Value.absent(),
    this.totalDividendsMinor = const Value.absent(),
    this.currency = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AssetLotsOrPositionsCompanion.insert({
    required String id,
    required String accountId,
    required String categoryId,
    required String assetId,
    this.unitsHeld = const Value.absent(),
    this.totalCostBasisMinor = const Value.absent(),
    this.realizedPlMinor = const Value.absent(),
    this.totalDividendsMinor = const Value.absent(),
    required String currency,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        accountId = Value(accountId),
        categoryId = Value(categoryId),
        assetId = Value(assetId),
        currency = Value(currency),
        updatedAt = Value(updatedAt);
  static Insertable<AssetPositionRow> custom({
    Expression<String>? id,
    Expression<String>? accountId,
    Expression<String>? categoryId,
    Expression<String>? assetId,
    Expression<String>? unitsHeld,
    Expression<int>? totalCostBasisMinor,
    Expression<int>? realizedPlMinor,
    Expression<int>? totalDividendsMinor,
    Expression<String>? currency,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (accountId != null) 'account_id': accountId,
      if (categoryId != null) 'category_id': categoryId,
      if (assetId != null) 'asset_id': assetId,
      if (unitsHeld != null) 'units_held': unitsHeld,
      if (totalCostBasisMinor != null)
        'total_cost_basis_minor': totalCostBasisMinor,
      if (realizedPlMinor != null) 'realized_pl_minor': realizedPlMinor,
      if (totalDividendsMinor != null)
        'total_dividends_minor': totalDividendsMinor,
      if (currency != null) 'currency': currency,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AssetLotsOrPositionsCompanion copyWith(
      {Value<String>? id,
      Value<String>? accountId,
      Value<String>? categoryId,
      Value<String>? assetId,
      Value<Decimal>? unitsHeld,
      Value<int>? totalCostBasisMinor,
      Value<int>? realizedPlMinor,
      Value<int>? totalDividendsMinor,
      Value<String>? currency,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return AssetLotsOrPositionsCompanion(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      categoryId: categoryId ?? this.categoryId,
      assetId: assetId ?? this.assetId,
      unitsHeld: unitsHeld ?? this.unitsHeld,
      totalCostBasisMinor: totalCostBasisMinor ?? this.totalCostBasisMinor,
      realizedPlMinor: realizedPlMinor ?? this.realizedPlMinor,
      totalDividendsMinor: totalDividendsMinor ?? this.totalDividendsMinor,
      currency: currency ?? this.currency,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (assetId.present) {
      map['asset_id'] = Variable<String>(assetId.value);
    }
    if (unitsHeld.present) {
      map['units_held'] = Variable<String>($AssetLotsOrPositionsTable
          .$converterunitsHeld
          .toSql(unitsHeld.value));
    }
    if (totalCostBasisMinor.present) {
      map['total_cost_basis_minor'] = Variable<int>(totalCostBasisMinor.value);
    }
    if (realizedPlMinor.present) {
      map['realized_pl_minor'] = Variable<int>(realizedPlMinor.value);
    }
    if (totalDividendsMinor.present) {
      map['total_dividends_minor'] = Variable<int>(totalDividendsMinor.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>($AssetLotsOrPositionsTable
          .$converterupdatedAt
          .toSql(updatedAt.value));
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AssetLotsOrPositionsCompanion(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('categoryId: $categoryId, ')
          ..write('assetId: $assetId, ')
          ..write('unitsHeld: $unitsHeld, ')
          ..write('totalCostBasisMinor: $totalCostBasisMinor, ')
          ..write('realizedPlMinor: $realizedPlMinor, ')
          ..write('totalDividendsMinor: $totalDividendsMinor, ')
          ..write('currency: $currency, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AssetTradeRecordsTable extends AssetTradeRecords
    with TableInfo<$AssetTradeRecordsTable, AssetTradeRecordRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AssetTradeRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _transactionIdMeta =
      const VerificationMeta('transactionId');
  @override
  late final GeneratedColumn<String> transactionId = GeneratedColumn<String>(
      'transaction_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _positionIdMeta =
      const VerificationMeta('positionId');
  @override
  late final GeneratedColumn<String> positionId = GeneratedColumn<String>(
      'position_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _accountIdMeta =
      const VerificationMeta('accountId');
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
      'account_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _categoryIdMeta =
      const VerificationMeta('categoryId');
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
      'category_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _assetIdMeta =
      const VerificationMeta('assetId');
  @override
  late final GeneratedColumn<String> assetId = GeneratedColumn<String>(
      'asset_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _tradeTypeMeta =
      const VerificationMeta('tradeType');
  @override
  late final GeneratedColumn<String> tradeType = GeneratedColumn<String>(
      'trade_type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  late final GeneratedColumnWithTypeConverter<Decimal, String> units =
      GeneratedColumn<String>('units', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<Decimal>($AssetTradeRecordsTable.$converterunits);
  @override
  late final GeneratedColumnWithTypeConverter<Decimal, String> unitPrice =
      GeneratedColumn<String>('unit_price', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<Decimal>($AssetTradeRecordsTable.$converterunitPrice);
  static const VerificationMeta _grossAmountMinorMeta =
      const VerificationMeta('grossAmountMinor');
  @override
  late final GeneratedColumn<int> grossAmountMinor = GeneratedColumn<int>(
      'gross_amount_minor', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _feeMinorMeta =
      const VerificationMeta('feeMinor');
  @override
  late final GeneratedColumn<int> feeMinor = GeneratedColumn<int>(
      'fee_minor', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _netCashImpactMinorMeta =
      const VerificationMeta('netCashImpactMinor');
  @override
  late final GeneratedColumn<int> netCashImpactMinor = GeneratedColumn<int>(
      'net_cash_impact_minor', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _costBasisDeltaMinorMeta =
      const VerificationMeta('costBasisDeltaMinor');
  @override
  late final GeneratedColumn<int> costBasisDeltaMinor = GeneratedColumn<int>(
      'cost_basis_delta_minor', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _realizedPlMinorMeta =
      const VerificationMeta('realizedPlMinor');
  @override
  late final GeneratedColumn<int> realizedPlMinor = GeneratedColumn<int>(
      'realized_pl_minor', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> executedAt =
      GeneratedColumn<int>('executed_at', aliasedName, false,
              type: DriftSqlType.int, requiredDuringInsert: true)
          .withConverter<DateTime>(
              $AssetTradeRecordsTable.$converterexecutedAt);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        transactionId,
        positionId,
        accountId,
        categoryId,
        assetId,
        tradeType,
        units,
        unitPrice,
        grossAmountMinor,
        feeMinor,
        netCashImpactMinor,
        costBasisDeltaMinor,
        realizedPlMinor,
        executedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'asset_trade_records';
  @override
  VerificationContext validateIntegrity(
      Insertable<AssetTradeRecordRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('transaction_id')) {
      context.handle(
          _transactionIdMeta,
          transactionId.isAcceptableOrUnknown(
              data['transaction_id']!, _transactionIdMeta));
    } else if (isInserting) {
      context.missing(_transactionIdMeta);
    }
    if (data.containsKey('position_id')) {
      context.handle(
          _positionIdMeta,
          positionId.isAcceptableOrUnknown(
              data['position_id']!, _positionIdMeta));
    } else if (isInserting) {
      context.missing(_positionIdMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(_accountIdMeta,
          accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta));
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
          _categoryIdMeta,
          categoryId.isAcceptableOrUnknown(
              data['category_id']!, _categoryIdMeta));
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    if (data.containsKey('asset_id')) {
      context.handle(_assetIdMeta,
          assetId.isAcceptableOrUnknown(data['asset_id']!, _assetIdMeta));
    } else if (isInserting) {
      context.missing(_assetIdMeta);
    }
    if (data.containsKey('trade_type')) {
      context.handle(_tradeTypeMeta,
          tradeType.isAcceptableOrUnknown(data['trade_type']!, _tradeTypeMeta));
    } else if (isInserting) {
      context.missing(_tradeTypeMeta);
    }
    if (data.containsKey('gross_amount_minor')) {
      context.handle(
          _grossAmountMinorMeta,
          grossAmountMinor.isAcceptableOrUnknown(
              data['gross_amount_minor']!, _grossAmountMinorMeta));
    } else if (isInserting) {
      context.missing(_grossAmountMinorMeta);
    }
    if (data.containsKey('fee_minor')) {
      context.handle(_feeMinorMeta,
          feeMinor.isAcceptableOrUnknown(data['fee_minor']!, _feeMinorMeta));
    }
    if (data.containsKey('net_cash_impact_minor')) {
      context.handle(
          _netCashImpactMinorMeta,
          netCashImpactMinor.isAcceptableOrUnknown(
              data['net_cash_impact_minor']!, _netCashImpactMinorMeta));
    } else if (isInserting) {
      context.missing(_netCashImpactMinorMeta);
    }
    if (data.containsKey('cost_basis_delta_minor')) {
      context.handle(
          _costBasisDeltaMinorMeta,
          costBasisDeltaMinor.isAcceptableOrUnknown(
              data['cost_basis_delta_minor']!, _costBasisDeltaMinorMeta));
    } else if (isInserting) {
      context.missing(_costBasisDeltaMinorMeta);
    }
    if (data.containsKey('realized_pl_minor')) {
      context.handle(
          _realizedPlMinorMeta,
          realizedPlMinor.isAcceptableOrUnknown(
              data['realized_pl_minor']!, _realizedPlMinorMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AssetTradeRecordRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AssetTradeRecordRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      transactionId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}transaction_id'])!,
      positionId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}position_id'])!,
      accountId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}account_id'])!,
      categoryId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}category_id'])!,
      assetId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}asset_id'])!,
      tradeType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}trade_type'])!,
      units: $AssetTradeRecordsTable.$converterunits.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}units'])!),
      unitPrice: $AssetTradeRecordsTable.$converterunitPrice.fromSql(
          attachedDatabase.typeMapping.read(
              DriftSqlType.string, data['${effectivePrefix}unit_price'])!),
      grossAmountMinor: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}gross_amount_minor'])!,
      feeMinor: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}fee_minor'])!,
      netCashImpactMinor: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}net_cash_impact_minor'])!,
      costBasisDeltaMinor: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}cost_basis_delta_minor'])!,
      realizedPlMinor: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}realized_pl_minor'])!,
      executedAt: $AssetTradeRecordsTable.$converterexecutedAt.fromSql(
          attachedDatabase.typeMapping
              .read(DriftSqlType.int, data['${effectivePrefix}executed_at'])!),
    );
  }

  @override
  $AssetTradeRecordsTable createAlias(String alias) {
    return $AssetTradeRecordsTable(attachedDatabase, alias);
  }

  static TypeConverter<Decimal, String> $converterunits =
      const DecimalTextConverter();
  static TypeConverter<Decimal, String> $converterunitPrice =
      const DecimalTextConverter();
  static TypeConverter<DateTime, int> $converterexecutedAt =
      const EpochMillisConverter();
}

class AssetTradeRecordRow extends DataClass
    implements Insertable<AssetTradeRecordRow> {
  final String id;
  final String transactionId;
  final String positionId;
  final String accountId;
  final String categoryId;
  final String assetId;

  /// One of: 'buy', 'sell', 'dividend'.
  final String tradeType;

  /// Trade quantity ('0' for dividend) as exact Decimal TEXT.
  final Decimal units;

  /// Unit execution price ('0' or per-unit yield for dividend) as exact Decimal TEXT.
  final Decimal unitPrice;
  final int grossAmountMinor;
  final int feeMinor;

  /// Signed cash impact on `(account_id, category_id)`:
  /// buy = `-(gross + fee)`, sell = `gross - fee`, dividend = `gross - fee`.
  final int netCashImpactMinor;

  /// Signed change to `asset_lots_or_positions.total_cost_basis_minor`:
  /// buy = `+(gross + fee)`, sell = `-released_cost_basis`, dividend = `0`.
  final int costBasisDeltaMinor;

  /// Realized P/L recognized by this trade (`0` for buy/dividend).
  final int realizedPlMinor;
  final DateTime executedAt;
  const AssetTradeRecordRow(
      {required this.id,
      required this.transactionId,
      required this.positionId,
      required this.accountId,
      required this.categoryId,
      required this.assetId,
      required this.tradeType,
      required this.units,
      required this.unitPrice,
      required this.grossAmountMinor,
      required this.feeMinor,
      required this.netCashImpactMinor,
      required this.costBasisDeltaMinor,
      required this.realizedPlMinor,
      required this.executedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['transaction_id'] = Variable<String>(transactionId);
    map['position_id'] = Variable<String>(positionId);
    map['account_id'] = Variable<String>(accountId);
    map['category_id'] = Variable<String>(categoryId);
    map['asset_id'] = Variable<String>(assetId);
    map['trade_type'] = Variable<String>(tradeType);
    {
      map['units'] = Variable<String>(
          $AssetTradeRecordsTable.$converterunits.toSql(units));
    }
    {
      map['unit_price'] = Variable<String>(
          $AssetTradeRecordsTable.$converterunitPrice.toSql(unitPrice));
    }
    map['gross_amount_minor'] = Variable<int>(grossAmountMinor);
    map['fee_minor'] = Variable<int>(feeMinor);
    map['net_cash_impact_minor'] = Variable<int>(netCashImpactMinor);
    map['cost_basis_delta_minor'] = Variable<int>(costBasisDeltaMinor);
    map['realized_pl_minor'] = Variable<int>(realizedPlMinor);
    {
      map['executed_at'] = Variable<int>(
          $AssetTradeRecordsTable.$converterexecutedAt.toSql(executedAt));
    }
    return map;
  }

  AssetTradeRecordsCompanion toCompanion(bool nullToAbsent) {
    return AssetTradeRecordsCompanion(
      id: Value(id),
      transactionId: Value(transactionId),
      positionId: Value(positionId),
      accountId: Value(accountId),
      categoryId: Value(categoryId),
      assetId: Value(assetId),
      tradeType: Value(tradeType),
      units: Value(units),
      unitPrice: Value(unitPrice),
      grossAmountMinor: Value(grossAmountMinor),
      feeMinor: Value(feeMinor),
      netCashImpactMinor: Value(netCashImpactMinor),
      costBasisDeltaMinor: Value(costBasisDeltaMinor),
      realizedPlMinor: Value(realizedPlMinor),
      executedAt: Value(executedAt),
    );
  }

  factory AssetTradeRecordRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AssetTradeRecordRow(
      id: serializer.fromJson<String>(json['id']),
      transactionId: serializer.fromJson<String>(json['transactionId']),
      positionId: serializer.fromJson<String>(json['positionId']),
      accountId: serializer.fromJson<String>(json['accountId']),
      categoryId: serializer.fromJson<String>(json['categoryId']),
      assetId: serializer.fromJson<String>(json['assetId']),
      tradeType: serializer.fromJson<String>(json['tradeType']),
      units: serializer.fromJson<Decimal>(json['units']),
      unitPrice: serializer.fromJson<Decimal>(json['unitPrice']),
      grossAmountMinor: serializer.fromJson<int>(json['grossAmountMinor']),
      feeMinor: serializer.fromJson<int>(json['feeMinor']),
      netCashImpactMinor: serializer.fromJson<int>(json['netCashImpactMinor']),
      costBasisDeltaMinor:
          serializer.fromJson<int>(json['costBasisDeltaMinor']),
      realizedPlMinor: serializer.fromJson<int>(json['realizedPlMinor']),
      executedAt: serializer.fromJson<DateTime>(json['executedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'transactionId': serializer.toJson<String>(transactionId),
      'positionId': serializer.toJson<String>(positionId),
      'accountId': serializer.toJson<String>(accountId),
      'categoryId': serializer.toJson<String>(categoryId),
      'assetId': serializer.toJson<String>(assetId),
      'tradeType': serializer.toJson<String>(tradeType),
      'units': serializer.toJson<Decimal>(units),
      'unitPrice': serializer.toJson<Decimal>(unitPrice),
      'grossAmountMinor': serializer.toJson<int>(grossAmountMinor),
      'feeMinor': serializer.toJson<int>(feeMinor),
      'netCashImpactMinor': serializer.toJson<int>(netCashImpactMinor),
      'costBasisDeltaMinor': serializer.toJson<int>(costBasisDeltaMinor),
      'realizedPlMinor': serializer.toJson<int>(realizedPlMinor),
      'executedAt': serializer.toJson<DateTime>(executedAt),
    };
  }

  AssetTradeRecordRow copyWith(
          {String? id,
          String? transactionId,
          String? positionId,
          String? accountId,
          String? categoryId,
          String? assetId,
          String? tradeType,
          Decimal? units,
          Decimal? unitPrice,
          int? grossAmountMinor,
          int? feeMinor,
          int? netCashImpactMinor,
          int? costBasisDeltaMinor,
          int? realizedPlMinor,
          DateTime? executedAt}) =>
      AssetTradeRecordRow(
        id: id ?? this.id,
        transactionId: transactionId ?? this.transactionId,
        positionId: positionId ?? this.positionId,
        accountId: accountId ?? this.accountId,
        categoryId: categoryId ?? this.categoryId,
        assetId: assetId ?? this.assetId,
        tradeType: tradeType ?? this.tradeType,
        units: units ?? this.units,
        unitPrice: unitPrice ?? this.unitPrice,
        grossAmountMinor: grossAmountMinor ?? this.grossAmountMinor,
        feeMinor: feeMinor ?? this.feeMinor,
        netCashImpactMinor: netCashImpactMinor ?? this.netCashImpactMinor,
        costBasisDeltaMinor: costBasisDeltaMinor ?? this.costBasisDeltaMinor,
        realizedPlMinor: realizedPlMinor ?? this.realizedPlMinor,
        executedAt: executedAt ?? this.executedAt,
      );
  AssetTradeRecordRow copyWithCompanion(AssetTradeRecordsCompanion data) {
    return AssetTradeRecordRow(
      id: data.id.present ? data.id.value : this.id,
      transactionId: data.transactionId.present
          ? data.transactionId.value
          : this.transactionId,
      positionId:
          data.positionId.present ? data.positionId.value : this.positionId,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      categoryId:
          data.categoryId.present ? data.categoryId.value : this.categoryId,
      assetId: data.assetId.present ? data.assetId.value : this.assetId,
      tradeType: data.tradeType.present ? data.tradeType.value : this.tradeType,
      units: data.units.present ? data.units.value : this.units,
      unitPrice: data.unitPrice.present ? data.unitPrice.value : this.unitPrice,
      grossAmountMinor: data.grossAmountMinor.present
          ? data.grossAmountMinor.value
          : this.grossAmountMinor,
      feeMinor: data.feeMinor.present ? data.feeMinor.value : this.feeMinor,
      netCashImpactMinor: data.netCashImpactMinor.present
          ? data.netCashImpactMinor.value
          : this.netCashImpactMinor,
      costBasisDeltaMinor: data.costBasisDeltaMinor.present
          ? data.costBasisDeltaMinor.value
          : this.costBasisDeltaMinor,
      realizedPlMinor: data.realizedPlMinor.present
          ? data.realizedPlMinor.value
          : this.realizedPlMinor,
      executedAt:
          data.executedAt.present ? data.executedAt.value : this.executedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AssetTradeRecordRow(')
          ..write('id: $id, ')
          ..write('transactionId: $transactionId, ')
          ..write('positionId: $positionId, ')
          ..write('accountId: $accountId, ')
          ..write('categoryId: $categoryId, ')
          ..write('assetId: $assetId, ')
          ..write('tradeType: $tradeType, ')
          ..write('units: $units, ')
          ..write('unitPrice: $unitPrice, ')
          ..write('grossAmountMinor: $grossAmountMinor, ')
          ..write('feeMinor: $feeMinor, ')
          ..write('netCashImpactMinor: $netCashImpactMinor, ')
          ..write('costBasisDeltaMinor: $costBasisDeltaMinor, ')
          ..write('realizedPlMinor: $realizedPlMinor, ')
          ..write('executedAt: $executedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      transactionId,
      positionId,
      accountId,
      categoryId,
      assetId,
      tradeType,
      units,
      unitPrice,
      grossAmountMinor,
      feeMinor,
      netCashImpactMinor,
      costBasisDeltaMinor,
      realizedPlMinor,
      executedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AssetTradeRecordRow &&
          other.id == this.id &&
          other.transactionId == this.transactionId &&
          other.positionId == this.positionId &&
          other.accountId == this.accountId &&
          other.categoryId == this.categoryId &&
          other.assetId == this.assetId &&
          other.tradeType == this.tradeType &&
          other.units == this.units &&
          other.unitPrice == this.unitPrice &&
          other.grossAmountMinor == this.grossAmountMinor &&
          other.feeMinor == this.feeMinor &&
          other.netCashImpactMinor == this.netCashImpactMinor &&
          other.costBasisDeltaMinor == this.costBasisDeltaMinor &&
          other.realizedPlMinor == this.realizedPlMinor &&
          other.executedAt == this.executedAt);
}

class AssetTradeRecordsCompanion extends UpdateCompanion<AssetTradeRecordRow> {
  final Value<String> id;
  final Value<String> transactionId;
  final Value<String> positionId;
  final Value<String> accountId;
  final Value<String> categoryId;
  final Value<String> assetId;
  final Value<String> tradeType;
  final Value<Decimal> units;
  final Value<Decimal> unitPrice;
  final Value<int> grossAmountMinor;
  final Value<int> feeMinor;
  final Value<int> netCashImpactMinor;
  final Value<int> costBasisDeltaMinor;
  final Value<int> realizedPlMinor;
  final Value<DateTime> executedAt;
  final Value<int> rowid;
  const AssetTradeRecordsCompanion({
    this.id = const Value.absent(),
    this.transactionId = const Value.absent(),
    this.positionId = const Value.absent(),
    this.accountId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.assetId = const Value.absent(),
    this.tradeType = const Value.absent(),
    this.units = const Value.absent(),
    this.unitPrice = const Value.absent(),
    this.grossAmountMinor = const Value.absent(),
    this.feeMinor = const Value.absent(),
    this.netCashImpactMinor = const Value.absent(),
    this.costBasisDeltaMinor = const Value.absent(),
    this.realizedPlMinor = const Value.absent(),
    this.executedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AssetTradeRecordsCompanion.insert({
    required String id,
    required String transactionId,
    required String positionId,
    required String accountId,
    required String categoryId,
    required String assetId,
    required String tradeType,
    required Decimal units,
    required Decimal unitPrice,
    required int grossAmountMinor,
    this.feeMinor = const Value.absent(),
    required int netCashImpactMinor,
    required int costBasisDeltaMinor,
    this.realizedPlMinor = const Value.absent(),
    required DateTime executedAt,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        transactionId = Value(transactionId),
        positionId = Value(positionId),
        accountId = Value(accountId),
        categoryId = Value(categoryId),
        assetId = Value(assetId),
        tradeType = Value(tradeType),
        units = Value(units),
        unitPrice = Value(unitPrice),
        grossAmountMinor = Value(grossAmountMinor),
        netCashImpactMinor = Value(netCashImpactMinor),
        costBasisDeltaMinor = Value(costBasisDeltaMinor),
        executedAt = Value(executedAt);
  static Insertable<AssetTradeRecordRow> custom({
    Expression<String>? id,
    Expression<String>? transactionId,
    Expression<String>? positionId,
    Expression<String>? accountId,
    Expression<String>? categoryId,
    Expression<String>? assetId,
    Expression<String>? tradeType,
    Expression<String>? units,
    Expression<String>? unitPrice,
    Expression<int>? grossAmountMinor,
    Expression<int>? feeMinor,
    Expression<int>? netCashImpactMinor,
    Expression<int>? costBasisDeltaMinor,
    Expression<int>? realizedPlMinor,
    Expression<int>? executedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (transactionId != null) 'transaction_id': transactionId,
      if (positionId != null) 'position_id': positionId,
      if (accountId != null) 'account_id': accountId,
      if (categoryId != null) 'category_id': categoryId,
      if (assetId != null) 'asset_id': assetId,
      if (tradeType != null) 'trade_type': tradeType,
      if (units != null) 'units': units,
      if (unitPrice != null) 'unit_price': unitPrice,
      if (grossAmountMinor != null) 'gross_amount_minor': grossAmountMinor,
      if (feeMinor != null) 'fee_minor': feeMinor,
      if (netCashImpactMinor != null)
        'net_cash_impact_minor': netCashImpactMinor,
      if (costBasisDeltaMinor != null)
        'cost_basis_delta_minor': costBasisDeltaMinor,
      if (realizedPlMinor != null) 'realized_pl_minor': realizedPlMinor,
      if (executedAt != null) 'executed_at': executedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AssetTradeRecordsCompanion copyWith(
      {Value<String>? id,
      Value<String>? transactionId,
      Value<String>? positionId,
      Value<String>? accountId,
      Value<String>? categoryId,
      Value<String>? assetId,
      Value<String>? tradeType,
      Value<Decimal>? units,
      Value<Decimal>? unitPrice,
      Value<int>? grossAmountMinor,
      Value<int>? feeMinor,
      Value<int>? netCashImpactMinor,
      Value<int>? costBasisDeltaMinor,
      Value<int>? realizedPlMinor,
      Value<DateTime>? executedAt,
      Value<int>? rowid}) {
    return AssetTradeRecordsCompanion(
      id: id ?? this.id,
      transactionId: transactionId ?? this.transactionId,
      positionId: positionId ?? this.positionId,
      accountId: accountId ?? this.accountId,
      categoryId: categoryId ?? this.categoryId,
      assetId: assetId ?? this.assetId,
      tradeType: tradeType ?? this.tradeType,
      units: units ?? this.units,
      unitPrice: unitPrice ?? this.unitPrice,
      grossAmountMinor: grossAmountMinor ?? this.grossAmountMinor,
      feeMinor: feeMinor ?? this.feeMinor,
      netCashImpactMinor: netCashImpactMinor ?? this.netCashImpactMinor,
      costBasisDeltaMinor: costBasisDeltaMinor ?? this.costBasisDeltaMinor,
      realizedPlMinor: realizedPlMinor ?? this.realizedPlMinor,
      executedAt: executedAt ?? this.executedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (transactionId.present) {
      map['transaction_id'] = Variable<String>(transactionId.value);
    }
    if (positionId.present) {
      map['position_id'] = Variable<String>(positionId.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (assetId.present) {
      map['asset_id'] = Variable<String>(assetId.value);
    }
    if (tradeType.present) {
      map['trade_type'] = Variable<String>(tradeType.value);
    }
    if (units.present) {
      map['units'] = Variable<String>(
          $AssetTradeRecordsTable.$converterunits.toSql(units.value));
    }
    if (unitPrice.present) {
      map['unit_price'] = Variable<String>(
          $AssetTradeRecordsTable.$converterunitPrice.toSql(unitPrice.value));
    }
    if (grossAmountMinor.present) {
      map['gross_amount_minor'] = Variable<int>(grossAmountMinor.value);
    }
    if (feeMinor.present) {
      map['fee_minor'] = Variable<int>(feeMinor.value);
    }
    if (netCashImpactMinor.present) {
      map['net_cash_impact_minor'] = Variable<int>(netCashImpactMinor.value);
    }
    if (costBasisDeltaMinor.present) {
      map['cost_basis_delta_minor'] = Variable<int>(costBasisDeltaMinor.value);
    }
    if (realizedPlMinor.present) {
      map['realized_pl_minor'] = Variable<int>(realizedPlMinor.value);
    }
    if (executedAt.present) {
      map['executed_at'] = Variable<int>(
          $AssetTradeRecordsTable.$converterexecutedAt.toSql(executedAt.value));
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AssetTradeRecordsCompanion(')
          ..write('id: $id, ')
          ..write('transactionId: $transactionId, ')
          ..write('positionId: $positionId, ')
          ..write('accountId: $accountId, ')
          ..write('categoryId: $categoryId, ')
          ..write('assetId: $assetId, ')
          ..write('tradeType: $tradeType, ')
          ..write('units: $units, ')
          ..write('unitPrice: $unitPrice, ')
          ..write('grossAmountMinor: $grossAmountMinor, ')
          ..write('feeMinor: $feeMinor, ')
          ..write('netCashImpactMinor: $netCashImpactMinor, ')
          ..write('costBasisDeltaMinor: $costBasisDeltaMinor, ')
          ..write('realizedPlMinor: $realizedPlMinor, ')
          ..write('executedAt: $executedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FxRatesTable extends FxRates with TableInfo<$FxRatesTable, FxRateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FxRatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _baseCurrencyMeta =
      const VerificationMeta('baseCurrency');
  @override
  late final GeneratedColumn<String> baseCurrency = GeneratedColumn<String>(
      'base_currency', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 3, maxTextLength: 6),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _quoteCurrencyMeta =
      const VerificationMeta('quoteCurrency');
  @override
  late final GeneratedColumn<String> quoteCurrency = GeneratedColumn<String>(
      'quote_currency', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 3, maxTextLength: 6),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  @override
  late final GeneratedColumnWithTypeConverter<Decimal, String> rate =
      GeneratedColumn<String>('rate', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<Decimal>($FxRatesTable.$converterrate);
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
      'source', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> fetchedAt =
      GeneratedColumn<int>('fetched_at', aliasedName, false,
              type: DriftSqlType.int, requiredDuringInsert: true)
          .withConverter<DateTime>($FxRatesTable.$converterfetchedAt);
  @override
  List<GeneratedColumn> get $columns =>
      [baseCurrency, quoteCurrency, rate, source, fetchedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'fx_rates';
  @override
  VerificationContext validateIntegrity(Insertable<FxRateRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('base_currency')) {
      context.handle(
          _baseCurrencyMeta,
          baseCurrency.isAcceptableOrUnknown(
              data['base_currency']!, _baseCurrencyMeta));
    } else if (isInserting) {
      context.missing(_baseCurrencyMeta);
    }
    if (data.containsKey('quote_currency')) {
      context.handle(
          _quoteCurrencyMeta,
          quoteCurrency.isAcceptableOrUnknown(
              data['quote_currency']!, _quoteCurrencyMeta));
    } else if (isInserting) {
      context.missing(_quoteCurrencyMeta);
    }
    if (data.containsKey('source')) {
      context.handle(_sourceMeta,
          source.isAcceptableOrUnknown(data['source']!, _sourceMeta));
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {baseCurrency, quoteCurrency};
  @override
  FxRateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FxRateRow(
      baseCurrency: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}base_currency'])!,
      quoteCurrency: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}quote_currency'])!,
      rate: $FxRatesTable.$converterrate.fromSql(attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}rate'])!),
      source: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}source'])!,
      fetchedAt: $FxRatesTable.$converterfetchedAt.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}fetched_at'])!),
    );
  }

  @override
  $FxRatesTable createAlias(String alias) {
    return $FxRatesTable(attachedDatabase, alias);
  }

  static TypeConverter<Decimal, String> $converterrate =
      const DecimalTextConverter();
  static TypeConverter<DateTime, int> $converterfetchedAt =
      const EpochMillisConverter();
}

class FxRateRow extends DataClass implements Insertable<FxRateRow> {
  final String baseCurrency;
  final String quoteCurrency;

  /// Exchange multiplier stored as exact Decimal TEXT.
  final Decimal rate;

  /// One of: 'frankfurter', 'manual'.
  final String source;
  final DateTime fetchedAt;
  const FxRateRow(
      {required this.baseCurrency,
      required this.quoteCurrency,
      required this.rate,
      required this.source,
      required this.fetchedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['base_currency'] = Variable<String>(baseCurrency);
    map['quote_currency'] = Variable<String>(quoteCurrency);
    {
      map['rate'] = Variable<String>($FxRatesTable.$converterrate.toSql(rate));
    }
    map['source'] = Variable<String>(source);
    {
      map['fetched_at'] =
          Variable<int>($FxRatesTable.$converterfetchedAt.toSql(fetchedAt));
    }
    return map;
  }

  FxRatesCompanion toCompanion(bool nullToAbsent) {
    return FxRatesCompanion(
      baseCurrency: Value(baseCurrency),
      quoteCurrency: Value(quoteCurrency),
      rate: Value(rate),
      source: Value(source),
      fetchedAt: Value(fetchedAt),
    );
  }

  factory FxRateRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FxRateRow(
      baseCurrency: serializer.fromJson<String>(json['baseCurrency']),
      quoteCurrency: serializer.fromJson<String>(json['quoteCurrency']),
      rate: serializer.fromJson<Decimal>(json['rate']),
      source: serializer.fromJson<String>(json['source']),
      fetchedAt: serializer.fromJson<DateTime>(json['fetchedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'baseCurrency': serializer.toJson<String>(baseCurrency),
      'quoteCurrency': serializer.toJson<String>(quoteCurrency),
      'rate': serializer.toJson<Decimal>(rate),
      'source': serializer.toJson<String>(source),
      'fetchedAt': serializer.toJson<DateTime>(fetchedAt),
    };
  }

  FxRateRow copyWith(
          {String? baseCurrency,
          String? quoteCurrency,
          Decimal? rate,
          String? source,
          DateTime? fetchedAt}) =>
      FxRateRow(
        baseCurrency: baseCurrency ?? this.baseCurrency,
        quoteCurrency: quoteCurrency ?? this.quoteCurrency,
        rate: rate ?? this.rate,
        source: source ?? this.source,
        fetchedAt: fetchedAt ?? this.fetchedAt,
      );
  FxRateRow copyWithCompanion(FxRatesCompanion data) {
    return FxRateRow(
      baseCurrency: data.baseCurrency.present
          ? data.baseCurrency.value
          : this.baseCurrency,
      quoteCurrency: data.quoteCurrency.present
          ? data.quoteCurrency.value
          : this.quoteCurrency,
      rate: data.rate.present ? data.rate.value : this.rate,
      source: data.source.present ? data.source.value : this.source,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FxRateRow(')
          ..write('baseCurrency: $baseCurrency, ')
          ..write('quoteCurrency: $quoteCurrency, ')
          ..write('rate: $rate, ')
          ..write('source: $source, ')
          ..write('fetchedAt: $fetchedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(baseCurrency, quoteCurrency, rate, source, fetchedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FxRateRow &&
          other.baseCurrency == this.baseCurrency &&
          other.quoteCurrency == this.quoteCurrency &&
          other.rate == this.rate &&
          other.source == this.source &&
          other.fetchedAt == this.fetchedAt);
}

class FxRatesCompanion extends UpdateCompanion<FxRateRow> {
  final Value<String> baseCurrency;
  final Value<String> quoteCurrency;
  final Value<Decimal> rate;
  final Value<String> source;
  final Value<DateTime> fetchedAt;
  final Value<int> rowid;
  const FxRatesCompanion({
    this.baseCurrency = const Value.absent(),
    this.quoteCurrency = const Value.absent(),
    this.rate = const Value.absent(),
    this.source = const Value.absent(),
    this.fetchedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FxRatesCompanion.insert({
    required String baseCurrency,
    required String quoteCurrency,
    required Decimal rate,
    required String source,
    required DateTime fetchedAt,
    this.rowid = const Value.absent(),
  })  : baseCurrency = Value(baseCurrency),
        quoteCurrency = Value(quoteCurrency),
        rate = Value(rate),
        source = Value(source),
        fetchedAt = Value(fetchedAt);
  static Insertable<FxRateRow> custom({
    Expression<String>? baseCurrency,
    Expression<String>? quoteCurrency,
    Expression<String>? rate,
    Expression<String>? source,
    Expression<int>? fetchedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (baseCurrency != null) 'base_currency': baseCurrency,
      if (quoteCurrency != null) 'quote_currency': quoteCurrency,
      if (rate != null) 'rate': rate,
      if (source != null) 'source': source,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FxRatesCompanion copyWith(
      {Value<String>? baseCurrency,
      Value<String>? quoteCurrency,
      Value<Decimal>? rate,
      Value<String>? source,
      Value<DateTime>? fetchedAt,
      Value<int>? rowid}) {
    return FxRatesCompanion(
      baseCurrency: baseCurrency ?? this.baseCurrency,
      quoteCurrency: quoteCurrency ?? this.quoteCurrency,
      rate: rate ?? this.rate,
      source: source ?? this.source,
      fetchedAt: fetchedAt ?? this.fetchedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (baseCurrency.present) {
      map['base_currency'] = Variable<String>(baseCurrency.value);
    }
    if (quoteCurrency.present) {
      map['quote_currency'] = Variable<String>(quoteCurrency.value);
    }
    if (rate.present) {
      map['rate'] =
          Variable<String>($FxRatesTable.$converterrate.toSql(rate.value));
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (fetchedAt.present) {
      map['fetched_at'] = Variable<int>(
          $FxRatesTable.$converterfetchedAt.toSql(fetchedAt.value));
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FxRatesCompanion(')
          ..write('baseCurrency: $baseCurrency, ')
          ..write('quoteCurrency: $quoteCurrency, ')
          ..write('rate: $rate, ')
          ..write('source: $source, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SplitTemplatesTable extends SplitTemplates
    with TableInfo<$SplitTemplatesTable, SplitTemplateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SplitTemplatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 100),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _defaultAccountIdMeta =
      const VerificationMeta('defaultAccountId');
  @override
  late final GeneratedColumn<String> defaultAccountId = GeneratedColumn<String>(
      'default_account_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _isActiveMeta =
      const VerificationMeta('isActive');
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
      'is_active', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_active" IN (0, 1))'),
      defaultValue: const Constant(true));
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>('created_at', aliasedName, false,
              type: DriftSqlType.int, requiredDuringInsert: true)
          .withConverter<DateTime>($SplitTemplatesTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>('updated_at', aliasedName, false,
              type: DriftSqlType.int, requiredDuringInsert: true)
          .withConverter<DateTime>($SplitTemplatesTable.$converterupdatedAt);
  @override
  List<GeneratedColumn> get $columns =>
      [id, name, defaultAccountId, isActive, createdAt, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'split_templates';
  @override
  VerificationContext validateIntegrity(Insertable<SplitTemplateRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('default_account_id')) {
      context.handle(
          _defaultAccountIdMeta,
          defaultAccountId.isAcceptableOrUnknown(
              data['default_account_id']!, _defaultAccountIdMeta));
    }
    if (data.containsKey('is_active')) {
      context.handle(_isActiveMeta,
          isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SplitTemplateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SplitTemplateRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      defaultAccountId: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}default_account_id']),
      isActive: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_active'])!,
      createdAt: $SplitTemplatesTable.$convertercreatedAt.fromSql(
          attachedDatabase.typeMapping
              .read(DriftSqlType.int, data['${effectivePrefix}created_at'])!),
      updatedAt: $SplitTemplatesTable.$converterupdatedAt.fromSql(
          attachedDatabase.typeMapping
              .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!),
    );
  }

  @override
  $SplitTemplatesTable createAlias(String alias) {
    return $SplitTemplatesTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const EpochMillisConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const EpochMillisConverter();
}

class SplitTemplateRow extends DataClass
    implements Insertable<SplitTemplateRow> {
  final String id;
  final String name;
  final String? defaultAccountId;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
  const SplitTemplateRow(
      {required this.id,
      required this.name,
      this.defaultAccountId,
      required this.isActive,
      required this.createdAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || defaultAccountId != null) {
      map['default_account_id'] = Variable<String>(defaultAccountId);
    }
    map['is_active'] = Variable<bool>(isActive);
    {
      map['created_at'] = Variable<int>(
          $SplitTemplatesTable.$convertercreatedAt.toSql(createdAt));
    }
    {
      map['updated_at'] = Variable<int>(
          $SplitTemplatesTable.$converterupdatedAt.toSql(updatedAt));
    }
    return map;
  }

  SplitTemplatesCompanion toCompanion(bool nullToAbsent) {
    return SplitTemplatesCompanion(
      id: Value(id),
      name: Value(name),
      defaultAccountId: defaultAccountId == null && nullToAbsent
          ? const Value.absent()
          : Value(defaultAccountId),
      isActive: Value(isActive),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory SplitTemplateRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SplitTemplateRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      defaultAccountId: serializer.fromJson<String?>(json['defaultAccountId']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'defaultAccountId': serializer.toJson<String?>(defaultAccountId),
      'isActive': serializer.toJson<bool>(isActive),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  SplitTemplateRow copyWith(
          {String? id,
          String? name,
          Value<String?> defaultAccountId = const Value.absent(),
          bool? isActive,
          DateTime? createdAt,
          DateTime? updatedAt}) =>
      SplitTemplateRow(
        id: id ?? this.id,
        name: name ?? this.name,
        defaultAccountId: defaultAccountId.present
            ? defaultAccountId.value
            : this.defaultAccountId,
        isActive: isActive ?? this.isActive,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  SplitTemplateRow copyWithCompanion(SplitTemplatesCompanion data) {
    return SplitTemplateRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      defaultAccountId: data.defaultAccountId.present
          ? data.defaultAccountId.value
          : this.defaultAccountId,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SplitTemplateRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('defaultAccountId: $defaultAccountId, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, defaultAccountId, isActive, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SplitTemplateRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.defaultAccountId == this.defaultAccountId &&
          other.isActive == this.isActive &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class SplitTemplatesCompanion extends UpdateCompanion<SplitTemplateRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> defaultAccountId;
  final Value<bool> isActive;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const SplitTemplatesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.defaultAccountId = const Value.absent(),
    this.isActive = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SplitTemplatesCompanion.insert({
    required String id,
    required String name,
    this.defaultAccountId = const Value.absent(),
    this.isActive = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        name = Value(name),
        createdAt = Value(createdAt),
        updatedAt = Value(updatedAt);
  static Insertable<SplitTemplateRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? defaultAccountId,
    Expression<bool>? isActive,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (defaultAccountId != null) 'default_account_id': defaultAccountId,
      if (isActive != null) 'is_active': isActive,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SplitTemplatesCompanion copyWith(
      {Value<String>? id,
      Value<String>? name,
      Value<String?>? defaultAccountId,
      Value<bool>? isActive,
      Value<DateTime>? createdAt,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return SplitTemplatesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      defaultAccountId: defaultAccountId ?? this.defaultAccountId,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (defaultAccountId.present) {
      map['default_account_id'] = Variable<String>(defaultAccountId.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
          $SplitTemplatesTable.$convertercreatedAt.toSql(createdAt.value));
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
          $SplitTemplatesTable.$converterupdatedAt.toSql(updatedAt.value));
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SplitTemplatesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('defaultAccountId: $defaultAccountId, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SplitTemplateItemsTable extends SplitTemplateItems
    with TableInfo<$SplitTemplateItemsTable, SplitTemplateItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SplitTemplateItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _templateIdMeta =
      const VerificationMeta('templateId');
  @override
  late final GeneratedColumn<String> templateId = GeneratedColumn<String>(
      'template_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _categoryIdMeta =
      const VerificationMeta('categoryId');
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
      'category_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _allocationBpsMeta =
      const VerificationMeta('allocationBps');
  @override
  late final GeneratedColumn<int> allocationBps = GeneratedColumn<int>(
      'allocation_bps', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _sortOrderMeta =
      const VerificationMeta('sortOrder');
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
      'sort_order', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  @override
  List<GeneratedColumn> get $columns =>
      [id, templateId, categoryId, allocationBps, sortOrder];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'split_template_items';
  @override
  VerificationContext validateIntegrity(
      Insertable<SplitTemplateItemRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('template_id')) {
      context.handle(
          _templateIdMeta,
          templateId.isAcceptableOrUnknown(
              data['template_id']!, _templateIdMeta));
    } else if (isInserting) {
      context.missing(_templateIdMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
          _categoryIdMeta,
          categoryId.isAcceptableOrUnknown(
              data['category_id']!, _categoryIdMeta));
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    if (data.containsKey('allocation_bps')) {
      context.handle(
          _allocationBpsMeta,
          allocationBps.isAcceptableOrUnknown(
              data['allocation_bps']!, _allocationBpsMeta));
    } else if (isInserting) {
      context.missing(_allocationBpsMeta);
    }
    if (data.containsKey('sort_order')) {
      context.handle(_sortOrderMeta,
          sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SplitTemplateItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SplitTemplateItemRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      templateId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}template_id'])!,
      categoryId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}category_id'])!,
      allocationBps: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}allocation_bps'])!,
      sortOrder: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}sort_order'])!,
    );
  }

  @override
  $SplitTemplateItemsTable createAlias(String alias) {
    return $SplitTemplateItemsTable(attachedDatabase, alias);
  }
}

class SplitTemplateItemRow extends DataClass
    implements Insertable<SplitTemplateItemRow> {
  final String id;
  final String templateId;
  final String categoryId;

  /// Basis points in `(0, 10000]` (e.g., `2550` = `25.50%`).
  final int allocationBps;
  final int sortOrder;
  const SplitTemplateItemRow(
      {required this.id,
      required this.templateId,
      required this.categoryId,
      required this.allocationBps,
      required this.sortOrder});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['template_id'] = Variable<String>(templateId);
    map['category_id'] = Variable<String>(categoryId);
    map['allocation_bps'] = Variable<int>(allocationBps);
    map['sort_order'] = Variable<int>(sortOrder);
    return map;
  }

  SplitTemplateItemsCompanion toCompanion(bool nullToAbsent) {
    return SplitTemplateItemsCompanion(
      id: Value(id),
      templateId: Value(templateId),
      categoryId: Value(categoryId),
      allocationBps: Value(allocationBps),
      sortOrder: Value(sortOrder),
    );
  }

  factory SplitTemplateItemRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SplitTemplateItemRow(
      id: serializer.fromJson<String>(json['id']),
      templateId: serializer.fromJson<String>(json['templateId']),
      categoryId: serializer.fromJson<String>(json['categoryId']),
      allocationBps: serializer.fromJson<int>(json['allocationBps']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'templateId': serializer.toJson<String>(templateId),
      'categoryId': serializer.toJson<String>(categoryId),
      'allocationBps': serializer.toJson<int>(allocationBps),
      'sortOrder': serializer.toJson<int>(sortOrder),
    };
  }

  SplitTemplateItemRow copyWith(
          {String? id,
          String? templateId,
          String? categoryId,
          int? allocationBps,
          int? sortOrder}) =>
      SplitTemplateItemRow(
        id: id ?? this.id,
        templateId: templateId ?? this.templateId,
        categoryId: categoryId ?? this.categoryId,
        allocationBps: allocationBps ?? this.allocationBps,
        sortOrder: sortOrder ?? this.sortOrder,
      );
  SplitTemplateItemRow copyWithCompanion(SplitTemplateItemsCompanion data) {
    return SplitTemplateItemRow(
      id: data.id.present ? data.id.value : this.id,
      templateId:
          data.templateId.present ? data.templateId.value : this.templateId,
      categoryId:
          data.categoryId.present ? data.categoryId.value : this.categoryId,
      allocationBps: data.allocationBps.present
          ? data.allocationBps.value
          : this.allocationBps,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SplitTemplateItemRow(')
          ..write('id: $id, ')
          ..write('templateId: $templateId, ')
          ..write('categoryId: $categoryId, ')
          ..write('allocationBps: $allocationBps, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, templateId, categoryId, allocationBps, sortOrder);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SplitTemplateItemRow &&
          other.id == this.id &&
          other.templateId == this.templateId &&
          other.categoryId == this.categoryId &&
          other.allocationBps == this.allocationBps &&
          other.sortOrder == this.sortOrder);
}

class SplitTemplateItemsCompanion
    extends UpdateCompanion<SplitTemplateItemRow> {
  final Value<String> id;
  final Value<String> templateId;
  final Value<String> categoryId;
  final Value<int> allocationBps;
  final Value<int> sortOrder;
  final Value<int> rowid;
  const SplitTemplateItemsCompanion({
    this.id = const Value.absent(),
    this.templateId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.allocationBps = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SplitTemplateItemsCompanion.insert({
    required String id,
    required String templateId,
    required String categoryId,
    required int allocationBps,
    this.sortOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        templateId = Value(templateId),
        categoryId = Value(categoryId),
        allocationBps = Value(allocationBps);
  static Insertable<SplitTemplateItemRow> custom({
    Expression<String>? id,
    Expression<String>? templateId,
    Expression<String>? categoryId,
    Expression<int>? allocationBps,
    Expression<int>? sortOrder,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (templateId != null) 'template_id': templateId,
      if (categoryId != null) 'category_id': categoryId,
      if (allocationBps != null) 'allocation_bps': allocationBps,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SplitTemplateItemsCompanion copyWith(
      {Value<String>? id,
      Value<String>? templateId,
      Value<String>? categoryId,
      Value<int>? allocationBps,
      Value<int>? sortOrder,
      Value<int>? rowid}) {
    return SplitTemplateItemsCompanion(
      id: id ?? this.id,
      templateId: templateId ?? this.templateId,
      categoryId: categoryId ?? this.categoryId,
      allocationBps: allocationBps ?? this.allocationBps,
      sortOrder: sortOrder ?? this.sortOrder,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (templateId.present) {
      map['template_id'] = Variable<String>(templateId.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (allocationBps.present) {
      map['allocation_bps'] = Variable<int>(allocationBps.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SplitTemplateItemsCompanion(')
          ..write('id: $id, ')
          ..write('templateId: $templateId, ')
          ..write('categoryId: $categoryId, ')
          ..write('allocationBps: $allocationBps, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AppSettingsTable extends AppSettings
    with TableInfo<$AppSettingsTable, AppSettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
      'key', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
      'value', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>('updated_at', aliasedName, false,
              type: DriftSqlType.int, requiredDuringInsert: true)
          .withConverter<DateTime>($AppSettingsTable.$converterupdatedAt);
  @override
  List<GeneratedColumn> get $columns => [key, value, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_settings';
  @override
  VerificationContext validateIntegrity(Insertable<AppSettingRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
          _keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
          _valueMeta, value.isAcceptableOrUnknown(data['value']!, _valueMeta));
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  AppSettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppSettingRow(
      key: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      value: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}value'])!,
      updatedAt: $AppSettingsTable.$converterupdatedAt.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!),
    );
  }

  @override
  $AppSettingsTable createAlias(String alias) {
    return $AppSettingsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterupdatedAt =
      const EpochMillisConverter();
}

class AppSettingRow extends DataClass implements Insertable<AppSettingRow> {
  final String key;
  final String value;
  final DateTime updatedAt;
  const AppSettingRow(
      {required this.key, required this.value, required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    {
      map['updated_at'] =
          Variable<int>($AppSettingsTable.$converterupdatedAt.toSql(updatedAt));
    }
    return map;
  }

  AppSettingsCompanion toCompanion(bool nullToAbsent) {
    return AppSettingsCompanion(
      key: Value(key),
      value: Value(value),
      updatedAt: Value(updatedAt),
    );
  }

  factory AppSettingRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppSettingRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  AppSettingRow copyWith({String? key, String? value, DateTime? updatedAt}) =>
      AppSettingRow(
        key: key ?? this.key,
        value: value ?? this.value,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  AppSettingRow copyWithCompanion(AppSettingsCompanion data) {
    return AppSettingRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingRow(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppSettingRow &&
          other.key == this.key &&
          other.value == this.value &&
          other.updatedAt == this.updatedAt);
}

class AppSettingsCompanion extends UpdateCompanion<AppSettingRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const AppSettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppSettingsCompanion.insert({
    required String key,
    required String value,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  })  : key = Value(key),
        value = Value(value),
        updatedAt = Value(updatedAt);
  static Insertable<AppSettingRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppSettingsCompanion copyWith(
      {Value<String>? key,
      Value<String>? value,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return AppSettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
          $AppSettingsTable.$converterupdatedAt.toSql(updatedAt.value));
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RecurringWorkflowsTable extends RecurringWorkflows
    with TableInfo<$RecurringWorkflowsTable, RecurringWorkflowRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecurringWorkflowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
      'title', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 120),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _isActiveMeta =
      const VerificationMeta('isActive');
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
      'is_active', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_active" IN (0, 1))'),
      defaultValue: const Constant(true));
  static const VerificationMeta _frequencyMeta =
      const VerificationMeta('frequency');
  @override
  late final GeneratedColumn<String> frequency = GeneratedColumn<String>(
      'frequency', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _intervalCountMeta =
      const VerificationMeta('intervalCount');
  @override
  late final GeneratedColumn<int> intervalCount = GeneratedColumn<int>(
      'interval_count', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _weekdaysCsvMeta =
      const VerificationMeta('weekdaysCsv');
  @override
  late final GeneratedColumn<String> weekdaysCsv = GeneratedColumn<String>(
      'weekdays_csv', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _dayOfMonthMeta =
      const VerificationMeta('dayOfMonth');
  @override
  late final GeneratedColumn<int> dayOfMonth = GeneratedColumn<int>(
      'day_of_month', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _monthOfYearMeta =
      const VerificationMeta('monthOfYear');
  @override
  late final GeneratedColumn<int> monthOfYear = GeneratedColumn<int>(
      'month_of_year', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> startDate =
      GeneratedColumn<int>('start_date', aliasedName, false,
              type: DriftSqlType.int, requiredDuringInsert: true)
          .withConverter<DateTime>(
              $RecurringWorkflowsTable.$converterstartDate);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> endDate =
      GeneratedColumn<int>('end_date', aliasedName, true,
              type: DriftSqlType.int, requiredDuringInsert: false)
          .withConverter<DateTime?>(
              $RecurringWorkflowsTable.$converterendDaten);
  static const VerificationMeta _maxOccurrencesMeta =
      const VerificationMeta('maxOccurrences');
  @override
  late final GeneratedColumn<int> maxOccurrences = GeneratedColumn<int>(
      'max_occurrences', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _occurrencesCompletedMeta =
      const VerificationMeta('occurrencesCompleted');
  @override
  late final GeneratedColumn<int> occurrencesCompleted = GeneratedColumn<int>(
      'occurrences_completed', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _executionBehaviorMeta =
      const VerificationMeta('executionBehavior');
  @override
  late final GeneratedColumn<String> executionBehavior =
      GeneratedColumn<String>('execution_behavior', aliasedName, false,
          type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> nextRunAt =
      GeneratedColumn<int>('next_run_at', aliasedName, true,
              type: DriftSqlType.int, requiredDuringInsert: false)
          .withConverter<DateTime?>(
              $RecurringWorkflowsTable.$converternextRunAtn);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> lastRunAt =
      GeneratedColumn<int>('last_run_at', aliasedName, true,
              type: DriftSqlType.int, requiredDuringInsert: false)
          .withConverter<DateTime?>(
              $RecurringWorkflowsTable.$converterlastRunAtn);
  static const VerificationMeta _lastErrorMeta =
      const VerificationMeta('lastError');
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
      'last_error', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>('created_at', aliasedName, false,
              type: DriftSqlType.int, requiredDuringInsert: true)
          .withConverter<DateTime>(
              $RecurringWorkflowsTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>('updated_at', aliasedName, false,
              type: DriftSqlType.int, requiredDuringInsert: true)
          .withConverter<DateTime>(
              $RecurringWorkflowsTable.$converterupdatedAt);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        title,
        isActive,
        frequency,
        intervalCount,
        weekdaysCsv,
        dayOfMonth,
        monthOfYear,
        startDate,
        endDate,
        maxOccurrences,
        occurrencesCompleted,
        executionBehavior,
        nextRunAt,
        lastRunAt,
        lastError,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recurring_workflows';
  @override
  VerificationContext validateIntegrity(
      Insertable<RecurringWorkflowRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
          _titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('is_active')) {
      context.handle(_isActiveMeta,
          isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta));
    }
    if (data.containsKey('frequency')) {
      context.handle(_frequencyMeta,
          frequency.isAcceptableOrUnknown(data['frequency']!, _frequencyMeta));
    } else if (isInserting) {
      context.missing(_frequencyMeta);
    }
    if (data.containsKey('interval_count')) {
      context.handle(
          _intervalCountMeta,
          intervalCount.isAcceptableOrUnknown(
              data['interval_count']!, _intervalCountMeta));
    }
    if (data.containsKey('weekdays_csv')) {
      context.handle(
          _weekdaysCsvMeta,
          weekdaysCsv.isAcceptableOrUnknown(
              data['weekdays_csv']!, _weekdaysCsvMeta));
    }
    if (data.containsKey('day_of_month')) {
      context.handle(
          _dayOfMonthMeta,
          dayOfMonth.isAcceptableOrUnknown(
              data['day_of_month']!, _dayOfMonthMeta));
    }
    if (data.containsKey('month_of_year')) {
      context.handle(
          _monthOfYearMeta,
          monthOfYear.isAcceptableOrUnknown(
              data['month_of_year']!, _monthOfYearMeta));
    }
    if (data.containsKey('max_occurrences')) {
      context.handle(
          _maxOccurrencesMeta,
          maxOccurrences.isAcceptableOrUnknown(
              data['max_occurrences']!, _maxOccurrencesMeta));
    }
    if (data.containsKey('occurrences_completed')) {
      context.handle(
          _occurrencesCompletedMeta,
          occurrencesCompleted.isAcceptableOrUnknown(
              data['occurrences_completed']!, _occurrencesCompletedMeta));
    }
    if (data.containsKey('execution_behavior')) {
      context.handle(
          _executionBehaviorMeta,
          executionBehavior.isAcceptableOrUnknown(
              data['execution_behavior']!, _executionBehaviorMeta));
    } else if (isInserting) {
      context.missing(_executionBehaviorMeta);
    }
    if (data.containsKey('last_error')) {
      context.handle(_lastErrorMeta,
          lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RecurringWorkflowRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RecurringWorkflowRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      title: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      isActive: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_active'])!,
      frequency: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}frequency'])!,
      intervalCount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}interval_count'])!,
      weekdaysCsv: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}weekdays_csv'])!,
      dayOfMonth: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}day_of_month']),
      monthOfYear: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}month_of_year']),
      startDate: $RecurringWorkflowsTable.$converterstartDate.fromSql(
          attachedDatabase.typeMapping
              .read(DriftSqlType.int, data['${effectivePrefix}start_date'])!),
      endDate: $RecurringWorkflowsTable.$converterendDaten.fromSql(
          attachedDatabase.typeMapping
              .read(DriftSqlType.int, data['${effectivePrefix}end_date'])),
      maxOccurrences: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}max_occurrences']),
      occurrencesCompleted: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}occurrences_completed'])!,
      executionBehavior: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}execution_behavior'])!,
      nextRunAt: $RecurringWorkflowsTable.$converternextRunAtn.fromSql(
          attachedDatabase.typeMapping
              .read(DriftSqlType.int, data['${effectivePrefix}next_run_at'])),
      lastRunAt: $RecurringWorkflowsTable.$converterlastRunAtn.fromSql(
          attachedDatabase.typeMapping
              .read(DriftSqlType.int, data['${effectivePrefix}last_run_at'])),
      lastError: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_error']),
      createdAt: $RecurringWorkflowsTable.$convertercreatedAt.fromSql(
          attachedDatabase.typeMapping
              .read(DriftSqlType.int, data['${effectivePrefix}created_at'])!),
      updatedAt: $RecurringWorkflowsTable.$converterupdatedAt.fromSql(
          attachedDatabase.typeMapping
              .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!),
    );
  }

  @override
  $RecurringWorkflowsTable createAlias(String alias) {
    return $RecurringWorkflowsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterstartDate =
      const EpochMillisConverter();
  static TypeConverter<DateTime, int> $converterendDate =
      const EpochMillisConverter();
  static TypeConverter<DateTime?, int?> $converterendDaten =
      NullAwareTypeConverter.wrap($converterendDate);
  static TypeConverter<DateTime, int> $converternextRunAt =
      const EpochMillisConverter();
  static TypeConverter<DateTime?, int?> $converternextRunAtn =
      NullAwareTypeConverter.wrap($converternextRunAt);
  static TypeConverter<DateTime, int> $converterlastRunAt =
      const EpochMillisConverter();
  static TypeConverter<DateTime?, int?> $converterlastRunAtn =
      NullAwareTypeConverter.wrap($converterlastRunAt);
  static TypeConverter<DateTime, int> $convertercreatedAt =
      const EpochMillisConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const EpochMillisConverter();
}

class RecurringWorkflowRow extends DataClass
    implements Insertable<RecurringWorkflowRow> {
  final String id;
  final String title;
  final bool isActive;

  /// 'weekly', 'monthly', or 'yearly'
  final String frequency;
  final int intervalCount;

  /// Comma-separated ISO weekdays (`1..7`) for weekly rules.
  final String weekdaysCsv;

  /// `1..31`, or `0` = last day of month (monthly/yearly).
  final int? dayOfMonth;

  /// `1..12` for yearly rules.
  final int? monthOfYear;
  final DateTime startDate;
  final DateTime? endDate;
  final int? maxOccurrences;
  final int occurrencesCompleted;

  /// 'auto_post' or 'ask_confirmation'
  final String executionBehavior;
  final DateTime? nextRunAt;
  final DateTime? lastRunAt;
  final String? lastError;
  final DateTime createdAt;
  final DateTime updatedAt;
  const RecurringWorkflowRow(
      {required this.id,
      required this.title,
      required this.isActive,
      required this.frequency,
      required this.intervalCount,
      required this.weekdaysCsv,
      this.dayOfMonth,
      this.monthOfYear,
      required this.startDate,
      this.endDate,
      this.maxOccurrences,
      required this.occurrencesCompleted,
      required this.executionBehavior,
      this.nextRunAt,
      this.lastRunAt,
      this.lastError,
      required this.createdAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    map['is_active'] = Variable<bool>(isActive);
    map['frequency'] = Variable<String>(frequency);
    map['interval_count'] = Variable<int>(intervalCount);
    map['weekdays_csv'] = Variable<String>(weekdaysCsv);
    if (!nullToAbsent || dayOfMonth != null) {
      map['day_of_month'] = Variable<int>(dayOfMonth);
    }
    if (!nullToAbsent || monthOfYear != null) {
      map['month_of_year'] = Variable<int>(monthOfYear);
    }
    {
      map['start_date'] = Variable<int>(
          $RecurringWorkflowsTable.$converterstartDate.toSql(startDate));
    }
    if (!nullToAbsent || endDate != null) {
      map['end_date'] = Variable<int>(
          $RecurringWorkflowsTable.$converterendDaten.toSql(endDate));
    }
    if (!nullToAbsent || maxOccurrences != null) {
      map['max_occurrences'] = Variable<int>(maxOccurrences);
    }
    map['occurrences_completed'] = Variable<int>(occurrencesCompleted);
    map['execution_behavior'] = Variable<String>(executionBehavior);
    if (!nullToAbsent || nextRunAt != null) {
      map['next_run_at'] = Variable<int>(
          $RecurringWorkflowsTable.$converternextRunAtn.toSql(nextRunAt));
    }
    if (!nullToAbsent || lastRunAt != null) {
      map['last_run_at'] = Variable<int>(
          $RecurringWorkflowsTable.$converterlastRunAtn.toSql(lastRunAt));
    }
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    {
      map['created_at'] = Variable<int>(
          $RecurringWorkflowsTable.$convertercreatedAt.toSql(createdAt));
    }
    {
      map['updated_at'] = Variable<int>(
          $RecurringWorkflowsTable.$converterupdatedAt.toSql(updatedAt));
    }
    return map;
  }

  RecurringWorkflowsCompanion toCompanion(bool nullToAbsent) {
    return RecurringWorkflowsCompanion(
      id: Value(id),
      title: Value(title),
      isActive: Value(isActive),
      frequency: Value(frequency),
      intervalCount: Value(intervalCount),
      weekdaysCsv: Value(weekdaysCsv),
      dayOfMonth: dayOfMonth == null && nullToAbsent
          ? const Value.absent()
          : Value(dayOfMonth),
      monthOfYear: monthOfYear == null && nullToAbsent
          ? const Value.absent()
          : Value(monthOfYear),
      startDate: Value(startDate),
      endDate: endDate == null && nullToAbsent
          ? const Value.absent()
          : Value(endDate),
      maxOccurrences: maxOccurrences == null && nullToAbsent
          ? const Value.absent()
          : Value(maxOccurrences),
      occurrencesCompleted: Value(occurrencesCompleted),
      executionBehavior: Value(executionBehavior),
      nextRunAt: nextRunAt == null && nullToAbsent
          ? const Value.absent()
          : Value(nextRunAt),
      lastRunAt: lastRunAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastRunAt),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory RecurringWorkflowRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RecurringWorkflowRow(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      frequency: serializer.fromJson<String>(json['frequency']),
      intervalCount: serializer.fromJson<int>(json['intervalCount']),
      weekdaysCsv: serializer.fromJson<String>(json['weekdaysCsv']),
      dayOfMonth: serializer.fromJson<int?>(json['dayOfMonth']),
      monthOfYear: serializer.fromJson<int?>(json['monthOfYear']),
      startDate: serializer.fromJson<DateTime>(json['startDate']),
      endDate: serializer.fromJson<DateTime?>(json['endDate']),
      maxOccurrences: serializer.fromJson<int?>(json['maxOccurrences']),
      occurrencesCompleted:
          serializer.fromJson<int>(json['occurrencesCompleted']),
      executionBehavior: serializer.fromJson<String>(json['executionBehavior']),
      nextRunAt: serializer.fromJson<DateTime?>(json['nextRunAt']),
      lastRunAt: serializer.fromJson<DateTime?>(json['lastRunAt']),
      lastError: serializer.fromJson<String?>(json['lastError']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'isActive': serializer.toJson<bool>(isActive),
      'frequency': serializer.toJson<String>(frequency),
      'intervalCount': serializer.toJson<int>(intervalCount),
      'weekdaysCsv': serializer.toJson<String>(weekdaysCsv),
      'dayOfMonth': serializer.toJson<int?>(dayOfMonth),
      'monthOfYear': serializer.toJson<int?>(monthOfYear),
      'startDate': serializer.toJson<DateTime>(startDate),
      'endDate': serializer.toJson<DateTime?>(endDate),
      'maxOccurrences': serializer.toJson<int?>(maxOccurrences),
      'occurrencesCompleted': serializer.toJson<int>(occurrencesCompleted),
      'executionBehavior': serializer.toJson<String>(executionBehavior),
      'nextRunAt': serializer.toJson<DateTime?>(nextRunAt),
      'lastRunAt': serializer.toJson<DateTime?>(lastRunAt),
      'lastError': serializer.toJson<String?>(lastError),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  RecurringWorkflowRow copyWith(
          {String? id,
          String? title,
          bool? isActive,
          String? frequency,
          int? intervalCount,
          String? weekdaysCsv,
          Value<int?> dayOfMonth = const Value.absent(),
          Value<int?> monthOfYear = const Value.absent(),
          DateTime? startDate,
          Value<DateTime?> endDate = const Value.absent(),
          Value<int?> maxOccurrences = const Value.absent(),
          int? occurrencesCompleted,
          String? executionBehavior,
          Value<DateTime?> nextRunAt = const Value.absent(),
          Value<DateTime?> lastRunAt = const Value.absent(),
          Value<String?> lastError = const Value.absent(),
          DateTime? createdAt,
          DateTime? updatedAt}) =>
      RecurringWorkflowRow(
        id: id ?? this.id,
        title: title ?? this.title,
        isActive: isActive ?? this.isActive,
        frequency: frequency ?? this.frequency,
        intervalCount: intervalCount ?? this.intervalCount,
        weekdaysCsv: weekdaysCsv ?? this.weekdaysCsv,
        dayOfMonth: dayOfMonth.present ? dayOfMonth.value : this.dayOfMonth,
        monthOfYear: monthOfYear.present ? monthOfYear.value : this.monthOfYear,
        startDate: startDate ?? this.startDate,
        endDate: endDate.present ? endDate.value : this.endDate,
        maxOccurrences:
            maxOccurrences.present ? maxOccurrences.value : this.maxOccurrences,
        occurrencesCompleted: occurrencesCompleted ?? this.occurrencesCompleted,
        executionBehavior: executionBehavior ?? this.executionBehavior,
        nextRunAt: nextRunAt.present ? nextRunAt.value : this.nextRunAt,
        lastRunAt: lastRunAt.present ? lastRunAt.value : this.lastRunAt,
        lastError: lastError.present ? lastError.value : this.lastError,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  RecurringWorkflowRow copyWithCompanion(RecurringWorkflowsCompanion data) {
    return RecurringWorkflowRow(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      frequency: data.frequency.present ? data.frequency.value : this.frequency,
      intervalCount: data.intervalCount.present
          ? data.intervalCount.value
          : this.intervalCount,
      weekdaysCsv:
          data.weekdaysCsv.present ? data.weekdaysCsv.value : this.weekdaysCsv,
      dayOfMonth:
          data.dayOfMonth.present ? data.dayOfMonth.value : this.dayOfMonth,
      monthOfYear:
          data.monthOfYear.present ? data.monthOfYear.value : this.monthOfYear,
      startDate: data.startDate.present ? data.startDate.value : this.startDate,
      endDate: data.endDate.present ? data.endDate.value : this.endDate,
      maxOccurrences: data.maxOccurrences.present
          ? data.maxOccurrences.value
          : this.maxOccurrences,
      occurrencesCompleted: data.occurrencesCompleted.present
          ? data.occurrencesCompleted.value
          : this.occurrencesCompleted,
      executionBehavior: data.executionBehavior.present
          ? data.executionBehavior.value
          : this.executionBehavior,
      nextRunAt: data.nextRunAt.present ? data.nextRunAt.value : this.nextRunAt,
      lastRunAt: data.lastRunAt.present ? data.lastRunAt.value : this.lastRunAt,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RecurringWorkflowRow(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('isActive: $isActive, ')
          ..write('frequency: $frequency, ')
          ..write('intervalCount: $intervalCount, ')
          ..write('weekdaysCsv: $weekdaysCsv, ')
          ..write('dayOfMonth: $dayOfMonth, ')
          ..write('monthOfYear: $monthOfYear, ')
          ..write('startDate: $startDate, ')
          ..write('endDate: $endDate, ')
          ..write('maxOccurrences: $maxOccurrences, ')
          ..write('occurrencesCompleted: $occurrencesCompleted, ')
          ..write('executionBehavior: $executionBehavior, ')
          ..write('nextRunAt: $nextRunAt, ')
          ..write('lastRunAt: $lastRunAt, ')
          ..write('lastError: $lastError, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      title,
      isActive,
      frequency,
      intervalCount,
      weekdaysCsv,
      dayOfMonth,
      monthOfYear,
      startDate,
      endDate,
      maxOccurrences,
      occurrencesCompleted,
      executionBehavior,
      nextRunAt,
      lastRunAt,
      lastError,
      createdAt,
      updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RecurringWorkflowRow &&
          other.id == this.id &&
          other.title == this.title &&
          other.isActive == this.isActive &&
          other.frequency == this.frequency &&
          other.intervalCount == this.intervalCount &&
          other.weekdaysCsv == this.weekdaysCsv &&
          other.dayOfMonth == this.dayOfMonth &&
          other.monthOfYear == this.monthOfYear &&
          other.startDate == this.startDate &&
          other.endDate == this.endDate &&
          other.maxOccurrences == this.maxOccurrences &&
          other.occurrencesCompleted == this.occurrencesCompleted &&
          other.executionBehavior == this.executionBehavior &&
          other.nextRunAt == this.nextRunAt &&
          other.lastRunAt == this.lastRunAt &&
          other.lastError == this.lastError &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class RecurringWorkflowsCompanion
    extends UpdateCompanion<RecurringWorkflowRow> {
  final Value<String> id;
  final Value<String> title;
  final Value<bool> isActive;
  final Value<String> frequency;
  final Value<int> intervalCount;
  final Value<String> weekdaysCsv;
  final Value<int?> dayOfMonth;
  final Value<int?> monthOfYear;
  final Value<DateTime> startDate;
  final Value<DateTime?> endDate;
  final Value<int?> maxOccurrences;
  final Value<int> occurrencesCompleted;
  final Value<String> executionBehavior;
  final Value<DateTime?> nextRunAt;
  final Value<DateTime?> lastRunAt;
  final Value<String?> lastError;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const RecurringWorkflowsCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.isActive = const Value.absent(),
    this.frequency = const Value.absent(),
    this.intervalCount = const Value.absent(),
    this.weekdaysCsv = const Value.absent(),
    this.dayOfMonth = const Value.absent(),
    this.monthOfYear = const Value.absent(),
    this.startDate = const Value.absent(),
    this.endDate = const Value.absent(),
    this.maxOccurrences = const Value.absent(),
    this.occurrencesCompleted = const Value.absent(),
    this.executionBehavior = const Value.absent(),
    this.nextRunAt = const Value.absent(),
    this.lastRunAt = const Value.absent(),
    this.lastError = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RecurringWorkflowsCompanion.insert({
    required String id,
    required String title,
    this.isActive = const Value.absent(),
    required String frequency,
    this.intervalCount = const Value.absent(),
    this.weekdaysCsv = const Value.absent(),
    this.dayOfMonth = const Value.absent(),
    this.monthOfYear = const Value.absent(),
    required DateTime startDate,
    this.endDate = const Value.absent(),
    this.maxOccurrences = const Value.absent(),
    this.occurrencesCompleted = const Value.absent(),
    required String executionBehavior,
    this.nextRunAt = const Value.absent(),
    this.lastRunAt = const Value.absent(),
    this.lastError = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        title = Value(title),
        frequency = Value(frequency),
        startDate = Value(startDate),
        executionBehavior = Value(executionBehavior),
        createdAt = Value(createdAt),
        updatedAt = Value(updatedAt);
  static Insertable<RecurringWorkflowRow> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<bool>? isActive,
    Expression<String>? frequency,
    Expression<int>? intervalCount,
    Expression<String>? weekdaysCsv,
    Expression<int>? dayOfMonth,
    Expression<int>? monthOfYear,
    Expression<int>? startDate,
    Expression<int>? endDate,
    Expression<int>? maxOccurrences,
    Expression<int>? occurrencesCompleted,
    Expression<String>? executionBehavior,
    Expression<int>? nextRunAt,
    Expression<int>? lastRunAt,
    Expression<String>? lastError,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (isActive != null) 'is_active': isActive,
      if (frequency != null) 'frequency': frequency,
      if (intervalCount != null) 'interval_count': intervalCount,
      if (weekdaysCsv != null) 'weekdays_csv': weekdaysCsv,
      if (dayOfMonth != null) 'day_of_month': dayOfMonth,
      if (monthOfYear != null) 'month_of_year': monthOfYear,
      if (startDate != null) 'start_date': startDate,
      if (endDate != null) 'end_date': endDate,
      if (maxOccurrences != null) 'max_occurrences': maxOccurrences,
      if (occurrencesCompleted != null)
        'occurrences_completed': occurrencesCompleted,
      if (executionBehavior != null) 'execution_behavior': executionBehavior,
      if (nextRunAt != null) 'next_run_at': nextRunAt,
      if (lastRunAt != null) 'last_run_at': lastRunAt,
      if (lastError != null) 'last_error': lastError,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RecurringWorkflowsCompanion copyWith(
      {Value<String>? id,
      Value<String>? title,
      Value<bool>? isActive,
      Value<String>? frequency,
      Value<int>? intervalCount,
      Value<String>? weekdaysCsv,
      Value<int?>? dayOfMonth,
      Value<int?>? monthOfYear,
      Value<DateTime>? startDate,
      Value<DateTime?>? endDate,
      Value<int?>? maxOccurrences,
      Value<int>? occurrencesCompleted,
      Value<String>? executionBehavior,
      Value<DateTime?>? nextRunAt,
      Value<DateTime?>? lastRunAt,
      Value<String?>? lastError,
      Value<DateTime>? createdAt,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return RecurringWorkflowsCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      isActive: isActive ?? this.isActive,
      frequency: frequency ?? this.frequency,
      intervalCount: intervalCount ?? this.intervalCount,
      weekdaysCsv: weekdaysCsv ?? this.weekdaysCsv,
      dayOfMonth: dayOfMonth ?? this.dayOfMonth,
      monthOfYear: monthOfYear ?? this.monthOfYear,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      maxOccurrences: maxOccurrences ?? this.maxOccurrences,
      occurrencesCompleted: occurrencesCompleted ?? this.occurrencesCompleted,
      executionBehavior: executionBehavior ?? this.executionBehavior,
      nextRunAt: nextRunAt ?? this.nextRunAt,
      lastRunAt: lastRunAt ?? this.lastRunAt,
      lastError: lastError ?? this.lastError,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (frequency.present) {
      map['frequency'] = Variable<String>(frequency.value);
    }
    if (intervalCount.present) {
      map['interval_count'] = Variable<int>(intervalCount.value);
    }
    if (weekdaysCsv.present) {
      map['weekdays_csv'] = Variable<String>(weekdaysCsv.value);
    }
    if (dayOfMonth.present) {
      map['day_of_month'] = Variable<int>(dayOfMonth.value);
    }
    if (monthOfYear.present) {
      map['month_of_year'] = Variable<int>(monthOfYear.value);
    }
    if (startDate.present) {
      map['start_date'] = Variable<int>(
          $RecurringWorkflowsTable.$converterstartDate.toSql(startDate.value));
    }
    if (endDate.present) {
      map['end_date'] = Variable<int>(
          $RecurringWorkflowsTable.$converterendDaten.toSql(endDate.value));
    }
    if (maxOccurrences.present) {
      map['max_occurrences'] = Variable<int>(maxOccurrences.value);
    }
    if (occurrencesCompleted.present) {
      map['occurrences_completed'] = Variable<int>(occurrencesCompleted.value);
    }
    if (executionBehavior.present) {
      map['execution_behavior'] = Variable<String>(executionBehavior.value);
    }
    if (nextRunAt.present) {
      map['next_run_at'] = Variable<int>(
          $RecurringWorkflowsTable.$converternextRunAtn.toSql(nextRunAt.value));
    }
    if (lastRunAt.present) {
      map['last_run_at'] = Variable<int>(
          $RecurringWorkflowsTable.$converterlastRunAtn.toSql(lastRunAt.value));
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
          $RecurringWorkflowsTable.$convertercreatedAt.toSql(createdAt.value));
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
          $RecurringWorkflowsTable.$converterupdatedAt.toSql(updatedAt.value));
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecurringWorkflowsCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('isActive: $isActive, ')
          ..write('frequency: $frequency, ')
          ..write('intervalCount: $intervalCount, ')
          ..write('weekdaysCsv: $weekdaysCsv, ')
          ..write('dayOfMonth: $dayOfMonth, ')
          ..write('monthOfYear: $monthOfYear, ')
          ..write('startDate: $startDate, ')
          ..write('endDate: $endDate, ')
          ..write('maxOccurrences: $maxOccurrences, ')
          ..write('occurrencesCompleted: $occurrencesCompleted, ')
          ..write('executionBehavior: $executionBehavior, ')
          ..write('nextRunAt: $nextRunAt, ')
          ..write('lastRunAt: $lastRunAt, ')
          ..write('lastError: $lastError, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RecurringWorkflowStepsTable extends RecurringWorkflowSteps
    with TableInfo<$RecurringWorkflowStepsTable, RecurringWorkflowStepRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecurringWorkflowStepsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _workflowIdMeta =
      const VerificationMeta('workflowId');
  @override
  late final GeneratedColumn<String> workflowId = GeneratedColumn<String>(
      'workflow_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _sortOrderMeta =
      const VerificationMeta('sortOrder');
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
      'sort_order', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _stepTypeMeta =
      const VerificationMeta('stepType');
  @override
  late final GeneratedColumn<String> stepType = GeneratedColumn<String>(
      'step_type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _amountModeMeta =
      const VerificationMeta('amountMode');
  @override
  late final GeneratedColumn<String> amountMode = GeneratedColumn<String>(
      'amount_mode', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('fixed'));
  static const VerificationMeta _amountMinorMeta =
      const VerificationMeta('amountMinor');
  @override
  late final GeneratedColumn<int> amountMinor = GeneratedColumn<int>(
      'amount_minor', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _percentBpsMeta =
      const VerificationMeta('percentBps');
  @override
  late final GeneratedColumn<int> percentBps = GeneratedColumn<int>(
      'percent_bps', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  @override
  late final GeneratedColumnWithTypeConverter<Decimal?, String> units =
      GeneratedColumn<String>('units', aliasedName, true,
              type: DriftSqlType.string, requiredDuringInsert: false)
          .withConverter<Decimal?>(
              $RecurringWorkflowStepsTable.$converterunitsn);
  static const VerificationMeta _assetBuyBasisMeta =
      const VerificationMeta('assetBuyBasis');
  @override
  late final GeneratedColumn<String> assetBuyBasis = GeneratedColumn<String>(
      'asset_buy_basis', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  late final GeneratedColumnWithTypeConverter<Decimal?, String>
      unitPriceOverride = GeneratedColumn<String>(
              'unit_price_override', aliasedName, true,
              type: DriftSqlType.string, requiredDuringInsert: false)
          .withConverter<Decimal?>(
              $RecurringWorkflowStepsTable.$converterunitPriceOverriden);
  static const VerificationMeta _feeMinorMeta =
      const VerificationMeta('feeMinor');
  @override
  late final GeneratedColumn<int> feeMinor = GeneratedColumn<int>(
      'fee_minor', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _accountIdMeta =
      const VerificationMeta('accountId');
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
      'account_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _toAccountIdMeta =
      const VerificationMeta('toAccountId');
  @override
  late final GeneratedColumn<String> toAccountId = GeneratedColumn<String>(
      'to_account_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _categoryIdMeta =
      const VerificationMeta('categoryId');
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
      'category_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _toCategoryIdMeta =
      const VerificationMeta('toCategoryId');
  @override
  late final GeneratedColumn<String> toCategoryId = GeneratedColumn<String>(
      'to_category_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _assetIdMeta =
      const VerificationMeta('assetId');
  @override
  late final GeneratedColumn<String> assetId = GeneratedColumn<String>(
      'asset_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _memoMeta = const VerificationMeta('memo');
  @override
  late final GeneratedColumn<String> memo = GeneratedColumn<String>(
      'memo', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        workflowId,
        sortOrder,
        stepType,
        amountMode,
        amountMinor,
        percentBps,
        units,
        assetBuyBasis,
        unitPriceOverride,
        feeMinor,
        accountId,
        toAccountId,
        categoryId,
        toCategoryId,
        assetId,
        memo
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recurring_workflow_steps';
  @override
  VerificationContext validateIntegrity(
      Insertable<RecurringWorkflowStepRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('workflow_id')) {
      context.handle(
          _workflowIdMeta,
          workflowId.isAcceptableOrUnknown(
              data['workflow_id']!, _workflowIdMeta));
    } else if (isInserting) {
      context.missing(_workflowIdMeta);
    }
    if (data.containsKey('sort_order')) {
      context.handle(_sortOrderMeta,
          sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta));
    }
    if (data.containsKey('step_type')) {
      context.handle(_stepTypeMeta,
          stepType.isAcceptableOrUnknown(data['step_type']!, _stepTypeMeta));
    } else if (isInserting) {
      context.missing(_stepTypeMeta);
    }
    if (data.containsKey('amount_mode')) {
      context.handle(
          _amountModeMeta,
          amountMode.isAcceptableOrUnknown(
              data['amount_mode']!, _amountModeMeta));
    }
    if (data.containsKey('amount_minor')) {
      context.handle(
          _amountMinorMeta,
          amountMinor.isAcceptableOrUnknown(
              data['amount_minor']!, _amountMinorMeta));
    }
    if (data.containsKey('percent_bps')) {
      context.handle(
          _percentBpsMeta,
          percentBps.isAcceptableOrUnknown(
              data['percent_bps']!, _percentBpsMeta));
    }
    if (data.containsKey('asset_buy_basis')) {
      context.handle(
          _assetBuyBasisMeta,
          assetBuyBasis.isAcceptableOrUnknown(
              data['asset_buy_basis']!, _assetBuyBasisMeta));
    }
    if (data.containsKey('fee_minor')) {
      context.handle(_feeMinorMeta,
          feeMinor.isAcceptableOrUnknown(data['fee_minor']!, _feeMinorMeta));
    }
    if (data.containsKey('account_id')) {
      context.handle(_accountIdMeta,
          accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta));
    }
    if (data.containsKey('to_account_id')) {
      context.handle(
          _toAccountIdMeta,
          toAccountId.isAcceptableOrUnknown(
              data['to_account_id']!, _toAccountIdMeta));
    }
    if (data.containsKey('category_id')) {
      context.handle(
          _categoryIdMeta,
          categoryId.isAcceptableOrUnknown(
              data['category_id']!, _categoryIdMeta));
    }
    if (data.containsKey('to_category_id')) {
      context.handle(
          _toCategoryIdMeta,
          toCategoryId.isAcceptableOrUnknown(
              data['to_category_id']!, _toCategoryIdMeta));
    }
    if (data.containsKey('asset_id')) {
      context.handle(_assetIdMeta,
          assetId.isAcceptableOrUnknown(data['asset_id']!, _assetIdMeta));
    }
    if (data.containsKey('memo')) {
      context.handle(
          _memoMeta, memo.isAcceptableOrUnknown(data['memo']!, _memoMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RecurringWorkflowStepRow map(Map<String, dynamic> data,
      {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RecurringWorkflowStepRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      workflowId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}workflow_id'])!,
      sortOrder: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}sort_order'])!,
      stepType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}step_type'])!,
      amountMode: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}amount_mode'])!,
      amountMinor: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}amount_minor'])!,
      percentBps: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}percent_bps']),
      units: $RecurringWorkflowStepsTable.$converterunitsn.fromSql(
          attachedDatabase.typeMapping
              .read(DriftSqlType.string, data['${effectivePrefix}units'])),
      assetBuyBasis: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}asset_buy_basis']),
      unitPriceOverride: $RecurringWorkflowStepsTable
          .$converterunitPriceOverriden
          .fromSql(attachedDatabase.typeMapping.read(DriftSqlType.string,
              data['${effectivePrefix}unit_price_override'])),
      feeMinor: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}fee_minor'])!,
      accountId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}account_id']),
      toAccountId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}to_account_id']),
      categoryId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}category_id']),
      toCategoryId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}to_category_id']),
      assetId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}asset_id']),
      memo: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}memo']),
    );
  }

  @override
  $RecurringWorkflowStepsTable createAlias(String alias) {
    return $RecurringWorkflowStepsTable(attachedDatabase, alias);
  }

  static TypeConverter<Decimal, String> $converterunits =
      const DecimalTextConverter();
  static TypeConverter<Decimal?, String?> $converterunitsn =
      NullAwareTypeConverter.wrap($converterunits);
  static TypeConverter<Decimal, String> $converterunitPriceOverride =
      const DecimalTextConverter();
  static TypeConverter<Decimal?, String?> $converterunitPriceOverriden =
      NullAwareTypeConverter.wrap($converterunitPriceOverride);
}

class RecurringWorkflowStepRow extends DataClass
    implements Insertable<RecurringWorkflowStepRow> {
  final String id;
  final String workflowId;
  final int sortOrder;

  /// 'deposit', 'withdrawal', 'account_transfer', 'category_reallocation', 'asset_buy'
  final String stepType;

  /// 'fixed' or 'percent_of_step1'
  final String amountMode;
  final int amountMinor;
  final int? percentBps;
  final Decimal? units;

  /// 'cash_budget' or 'fixed_units' (for asset_buy)
  final String? assetBuyBasis;
  final Decimal? unitPriceOverride;
  final int feeMinor;
  final String? accountId;
  final String? toAccountId;
  final String? categoryId;
  final String? toCategoryId;
  final String? assetId;
  final String? memo;
  const RecurringWorkflowStepRow(
      {required this.id,
      required this.workflowId,
      required this.sortOrder,
      required this.stepType,
      required this.amountMode,
      required this.amountMinor,
      this.percentBps,
      this.units,
      this.assetBuyBasis,
      this.unitPriceOverride,
      required this.feeMinor,
      this.accountId,
      this.toAccountId,
      this.categoryId,
      this.toCategoryId,
      this.assetId,
      this.memo});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['workflow_id'] = Variable<String>(workflowId);
    map['sort_order'] = Variable<int>(sortOrder);
    map['step_type'] = Variable<String>(stepType);
    map['amount_mode'] = Variable<String>(amountMode);
    map['amount_minor'] = Variable<int>(amountMinor);
    if (!nullToAbsent || percentBps != null) {
      map['percent_bps'] = Variable<int>(percentBps);
    }
    if (!nullToAbsent || units != null) {
      map['units'] = Variable<String>(
          $RecurringWorkflowStepsTable.$converterunitsn.toSql(units));
    }
    if (!nullToAbsent || assetBuyBasis != null) {
      map['asset_buy_basis'] = Variable<String>(assetBuyBasis);
    }
    if (!nullToAbsent || unitPriceOverride != null) {
      map['unit_price_override'] = Variable<String>($RecurringWorkflowStepsTable
          .$converterunitPriceOverriden
          .toSql(unitPriceOverride));
    }
    map['fee_minor'] = Variable<int>(feeMinor);
    if (!nullToAbsent || accountId != null) {
      map['account_id'] = Variable<String>(accountId);
    }
    if (!nullToAbsent || toAccountId != null) {
      map['to_account_id'] = Variable<String>(toAccountId);
    }
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    if (!nullToAbsent || toCategoryId != null) {
      map['to_category_id'] = Variable<String>(toCategoryId);
    }
    if (!nullToAbsent || assetId != null) {
      map['asset_id'] = Variable<String>(assetId);
    }
    if (!nullToAbsent || memo != null) {
      map['memo'] = Variable<String>(memo);
    }
    return map;
  }

  RecurringWorkflowStepsCompanion toCompanion(bool nullToAbsent) {
    return RecurringWorkflowStepsCompanion(
      id: Value(id),
      workflowId: Value(workflowId),
      sortOrder: Value(sortOrder),
      stepType: Value(stepType),
      amountMode: Value(amountMode),
      amountMinor: Value(amountMinor),
      percentBps: percentBps == null && nullToAbsent
          ? const Value.absent()
          : Value(percentBps),
      units:
          units == null && nullToAbsent ? const Value.absent() : Value(units),
      assetBuyBasis: assetBuyBasis == null && nullToAbsent
          ? const Value.absent()
          : Value(assetBuyBasis),
      unitPriceOverride: unitPriceOverride == null && nullToAbsent
          ? const Value.absent()
          : Value(unitPriceOverride),
      feeMinor: Value(feeMinor),
      accountId: accountId == null && nullToAbsent
          ? const Value.absent()
          : Value(accountId),
      toAccountId: toAccountId == null && nullToAbsent
          ? const Value.absent()
          : Value(toAccountId),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      toCategoryId: toCategoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(toCategoryId),
      assetId: assetId == null && nullToAbsent
          ? const Value.absent()
          : Value(assetId),
      memo: memo == null && nullToAbsent ? const Value.absent() : Value(memo),
    );
  }

  factory RecurringWorkflowStepRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RecurringWorkflowStepRow(
      id: serializer.fromJson<String>(json['id']),
      workflowId: serializer.fromJson<String>(json['workflowId']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      stepType: serializer.fromJson<String>(json['stepType']),
      amountMode: serializer.fromJson<String>(json['amountMode']),
      amountMinor: serializer.fromJson<int>(json['amountMinor']),
      percentBps: serializer.fromJson<int?>(json['percentBps']),
      units: serializer.fromJson<Decimal?>(json['units']),
      assetBuyBasis: serializer.fromJson<String?>(json['assetBuyBasis']),
      unitPriceOverride:
          serializer.fromJson<Decimal?>(json['unitPriceOverride']),
      feeMinor: serializer.fromJson<int>(json['feeMinor']),
      accountId: serializer.fromJson<String?>(json['accountId']),
      toAccountId: serializer.fromJson<String?>(json['toAccountId']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      toCategoryId: serializer.fromJson<String?>(json['toCategoryId']),
      assetId: serializer.fromJson<String?>(json['assetId']),
      memo: serializer.fromJson<String?>(json['memo']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'workflowId': serializer.toJson<String>(workflowId),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'stepType': serializer.toJson<String>(stepType),
      'amountMode': serializer.toJson<String>(amountMode),
      'amountMinor': serializer.toJson<int>(amountMinor),
      'percentBps': serializer.toJson<int?>(percentBps),
      'units': serializer.toJson<Decimal?>(units),
      'assetBuyBasis': serializer.toJson<String?>(assetBuyBasis),
      'unitPriceOverride': serializer.toJson<Decimal?>(unitPriceOverride),
      'feeMinor': serializer.toJson<int>(feeMinor),
      'accountId': serializer.toJson<String?>(accountId),
      'toAccountId': serializer.toJson<String?>(toAccountId),
      'categoryId': serializer.toJson<String?>(categoryId),
      'toCategoryId': serializer.toJson<String?>(toCategoryId),
      'assetId': serializer.toJson<String?>(assetId),
      'memo': serializer.toJson<String?>(memo),
    };
  }

  RecurringWorkflowStepRow copyWith(
          {String? id,
          String? workflowId,
          int? sortOrder,
          String? stepType,
          String? amountMode,
          int? amountMinor,
          Value<int?> percentBps = const Value.absent(),
          Value<Decimal?> units = const Value.absent(),
          Value<String?> assetBuyBasis = const Value.absent(),
          Value<Decimal?> unitPriceOverride = const Value.absent(),
          int? feeMinor,
          Value<String?> accountId = const Value.absent(),
          Value<String?> toAccountId = const Value.absent(),
          Value<String?> categoryId = const Value.absent(),
          Value<String?> toCategoryId = const Value.absent(),
          Value<String?> assetId = const Value.absent(),
          Value<String?> memo = const Value.absent()}) =>
      RecurringWorkflowStepRow(
        id: id ?? this.id,
        workflowId: workflowId ?? this.workflowId,
        sortOrder: sortOrder ?? this.sortOrder,
        stepType: stepType ?? this.stepType,
        amountMode: amountMode ?? this.amountMode,
        amountMinor: amountMinor ?? this.amountMinor,
        percentBps: percentBps.present ? percentBps.value : this.percentBps,
        units: units.present ? units.value : this.units,
        assetBuyBasis:
            assetBuyBasis.present ? assetBuyBasis.value : this.assetBuyBasis,
        unitPriceOverride: unitPriceOverride.present
            ? unitPriceOverride.value
            : this.unitPriceOverride,
        feeMinor: feeMinor ?? this.feeMinor,
        accountId: accountId.present ? accountId.value : this.accountId,
        toAccountId: toAccountId.present ? toAccountId.value : this.toAccountId,
        categoryId: categoryId.present ? categoryId.value : this.categoryId,
        toCategoryId:
            toCategoryId.present ? toCategoryId.value : this.toCategoryId,
        assetId: assetId.present ? assetId.value : this.assetId,
        memo: memo.present ? memo.value : this.memo,
      );
  RecurringWorkflowStepRow copyWithCompanion(
      RecurringWorkflowStepsCompanion data) {
    return RecurringWorkflowStepRow(
      id: data.id.present ? data.id.value : this.id,
      workflowId:
          data.workflowId.present ? data.workflowId.value : this.workflowId,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      stepType: data.stepType.present ? data.stepType.value : this.stepType,
      amountMode:
          data.amountMode.present ? data.amountMode.value : this.amountMode,
      amountMinor:
          data.amountMinor.present ? data.amountMinor.value : this.amountMinor,
      percentBps:
          data.percentBps.present ? data.percentBps.value : this.percentBps,
      units: data.units.present ? data.units.value : this.units,
      assetBuyBasis: data.assetBuyBasis.present
          ? data.assetBuyBasis.value
          : this.assetBuyBasis,
      unitPriceOverride: data.unitPriceOverride.present
          ? data.unitPriceOverride.value
          : this.unitPriceOverride,
      feeMinor: data.feeMinor.present ? data.feeMinor.value : this.feeMinor,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      toAccountId:
          data.toAccountId.present ? data.toAccountId.value : this.toAccountId,
      categoryId:
          data.categoryId.present ? data.categoryId.value : this.categoryId,
      toCategoryId: data.toCategoryId.present
          ? data.toCategoryId.value
          : this.toCategoryId,
      assetId: data.assetId.present ? data.assetId.value : this.assetId,
      memo: data.memo.present ? data.memo.value : this.memo,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RecurringWorkflowStepRow(')
          ..write('id: $id, ')
          ..write('workflowId: $workflowId, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('stepType: $stepType, ')
          ..write('amountMode: $amountMode, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('percentBps: $percentBps, ')
          ..write('units: $units, ')
          ..write('assetBuyBasis: $assetBuyBasis, ')
          ..write('unitPriceOverride: $unitPriceOverride, ')
          ..write('feeMinor: $feeMinor, ')
          ..write('accountId: $accountId, ')
          ..write('toAccountId: $toAccountId, ')
          ..write('categoryId: $categoryId, ')
          ..write('toCategoryId: $toCategoryId, ')
          ..write('assetId: $assetId, ')
          ..write('memo: $memo')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      workflowId,
      sortOrder,
      stepType,
      amountMode,
      amountMinor,
      percentBps,
      units,
      assetBuyBasis,
      unitPriceOverride,
      feeMinor,
      accountId,
      toAccountId,
      categoryId,
      toCategoryId,
      assetId,
      memo);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RecurringWorkflowStepRow &&
          other.id == this.id &&
          other.workflowId == this.workflowId &&
          other.sortOrder == this.sortOrder &&
          other.stepType == this.stepType &&
          other.amountMode == this.amountMode &&
          other.amountMinor == this.amountMinor &&
          other.percentBps == this.percentBps &&
          other.units == this.units &&
          other.assetBuyBasis == this.assetBuyBasis &&
          other.unitPriceOverride == this.unitPriceOverride &&
          other.feeMinor == this.feeMinor &&
          other.accountId == this.accountId &&
          other.toAccountId == this.toAccountId &&
          other.categoryId == this.categoryId &&
          other.toCategoryId == this.toCategoryId &&
          other.assetId == this.assetId &&
          other.memo == this.memo);
}

class RecurringWorkflowStepsCompanion
    extends UpdateCompanion<RecurringWorkflowStepRow> {
  final Value<String> id;
  final Value<String> workflowId;
  final Value<int> sortOrder;
  final Value<String> stepType;
  final Value<String> amountMode;
  final Value<int> amountMinor;
  final Value<int?> percentBps;
  final Value<Decimal?> units;
  final Value<String?> assetBuyBasis;
  final Value<Decimal?> unitPriceOverride;
  final Value<int> feeMinor;
  final Value<String?> accountId;
  final Value<String?> toAccountId;
  final Value<String?> categoryId;
  final Value<String?> toCategoryId;
  final Value<String?> assetId;
  final Value<String?> memo;
  final Value<int> rowid;
  const RecurringWorkflowStepsCompanion({
    this.id = const Value.absent(),
    this.workflowId = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.stepType = const Value.absent(),
    this.amountMode = const Value.absent(),
    this.amountMinor = const Value.absent(),
    this.percentBps = const Value.absent(),
    this.units = const Value.absent(),
    this.assetBuyBasis = const Value.absent(),
    this.unitPriceOverride = const Value.absent(),
    this.feeMinor = const Value.absent(),
    this.accountId = const Value.absent(),
    this.toAccountId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.toCategoryId = const Value.absent(),
    this.assetId = const Value.absent(),
    this.memo = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RecurringWorkflowStepsCompanion.insert({
    required String id,
    required String workflowId,
    this.sortOrder = const Value.absent(),
    required String stepType,
    this.amountMode = const Value.absent(),
    this.amountMinor = const Value.absent(),
    this.percentBps = const Value.absent(),
    this.units = const Value.absent(),
    this.assetBuyBasis = const Value.absent(),
    this.unitPriceOverride = const Value.absent(),
    this.feeMinor = const Value.absent(),
    this.accountId = const Value.absent(),
    this.toAccountId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.toCategoryId = const Value.absent(),
    this.assetId = const Value.absent(),
    this.memo = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        workflowId = Value(workflowId),
        stepType = Value(stepType);
  static Insertable<RecurringWorkflowStepRow> custom({
    Expression<String>? id,
    Expression<String>? workflowId,
    Expression<int>? sortOrder,
    Expression<String>? stepType,
    Expression<String>? amountMode,
    Expression<int>? amountMinor,
    Expression<int>? percentBps,
    Expression<String>? units,
    Expression<String>? assetBuyBasis,
    Expression<String>? unitPriceOverride,
    Expression<int>? feeMinor,
    Expression<String>? accountId,
    Expression<String>? toAccountId,
    Expression<String>? categoryId,
    Expression<String>? toCategoryId,
    Expression<String>? assetId,
    Expression<String>? memo,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (workflowId != null) 'workflow_id': workflowId,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (stepType != null) 'step_type': stepType,
      if (amountMode != null) 'amount_mode': amountMode,
      if (amountMinor != null) 'amount_minor': amountMinor,
      if (percentBps != null) 'percent_bps': percentBps,
      if (units != null) 'units': units,
      if (assetBuyBasis != null) 'asset_buy_basis': assetBuyBasis,
      if (unitPriceOverride != null) 'unit_price_override': unitPriceOverride,
      if (feeMinor != null) 'fee_minor': feeMinor,
      if (accountId != null) 'account_id': accountId,
      if (toAccountId != null) 'to_account_id': toAccountId,
      if (categoryId != null) 'category_id': categoryId,
      if (toCategoryId != null) 'to_category_id': toCategoryId,
      if (assetId != null) 'asset_id': assetId,
      if (memo != null) 'memo': memo,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RecurringWorkflowStepsCompanion copyWith(
      {Value<String>? id,
      Value<String>? workflowId,
      Value<int>? sortOrder,
      Value<String>? stepType,
      Value<String>? amountMode,
      Value<int>? amountMinor,
      Value<int?>? percentBps,
      Value<Decimal?>? units,
      Value<String?>? assetBuyBasis,
      Value<Decimal?>? unitPriceOverride,
      Value<int>? feeMinor,
      Value<String?>? accountId,
      Value<String?>? toAccountId,
      Value<String?>? categoryId,
      Value<String?>? toCategoryId,
      Value<String?>? assetId,
      Value<String?>? memo,
      Value<int>? rowid}) {
    return RecurringWorkflowStepsCompanion(
      id: id ?? this.id,
      workflowId: workflowId ?? this.workflowId,
      sortOrder: sortOrder ?? this.sortOrder,
      stepType: stepType ?? this.stepType,
      amountMode: amountMode ?? this.amountMode,
      amountMinor: amountMinor ?? this.amountMinor,
      percentBps: percentBps ?? this.percentBps,
      units: units ?? this.units,
      assetBuyBasis: assetBuyBasis ?? this.assetBuyBasis,
      unitPriceOverride: unitPriceOverride ?? this.unitPriceOverride,
      feeMinor: feeMinor ?? this.feeMinor,
      accountId: accountId ?? this.accountId,
      toAccountId: toAccountId ?? this.toAccountId,
      categoryId: categoryId ?? this.categoryId,
      toCategoryId: toCategoryId ?? this.toCategoryId,
      assetId: assetId ?? this.assetId,
      memo: memo ?? this.memo,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (workflowId.present) {
      map['workflow_id'] = Variable<String>(workflowId.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (stepType.present) {
      map['step_type'] = Variable<String>(stepType.value);
    }
    if (amountMode.present) {
      map['amount_mode'] = Variable<String>(amountMode.value);
    }
    if (amountMinor.present) {
      map['amount_minor'] = Variable<int>(amountMinor.value);
    }
    if (percentBps.present) {
      map['percent_bps'] = Variable<int>(percentBps.value);
    }
    if (units.present) {
      map['units'] = Variable<String>(
          $RecurringWorkflowStepsTable.$converterunitsn.toSql(units.value));
    }
    if (assetBuyBasis.present) {
      map['asset_buy_basis'] = Variable<String>(assetBuyBasis.value);
    }
    if (unitPriceOverride.present) {
      map['unit_price_override'] = Variable<String>($RecurringWorkflowStepsTable
          .$converterunitPriceOverriden
          .toSql(unitPriceOverride.value));
    }
    if (feeMinor.present) {
      map['fee_minor'] = Variable<int>(feeMinor.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (toAccountId.present) {
      map['to_account_id'] = Variable<String>(toAccountId.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (toCategoryId.present) {
      map['to_category_id'] = Variable<String>(toCategoryId.value);
    }
    if (assetId.present) {
      map['asset_id'] = Variable<String>(assetId.value);
    }
    if (memo.present) {
      map['memo'] = Variable<String>(memo.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecurringWorkflowStepsCompanion(')
          ..write('id: $id, ')
          ..write('workflowId: $workflowId, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('stepType: $stepType, ')
          ..write('amountMode: $amountMode, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('percentBps: $percentBps, ')
          ..write('units: $units, ')
          ..write('assetBuyBasis: $assetBuyBasis, ')
          ..write('unitPriceOverride: $unitPriceOverride, ')
          ..write('feeMinor: $feeMinor, ')
          ..write('accountId: $accountId, ')
          ..write('toAccountId: $toAccountId, ')
          ..write('categoryId: $categoryId, ')
          ..write('toCategoryId: $toCategoryId, ')
          ..write('assetId: $assetId, ')
          ..write('memo: $memo, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CaptureAccountRulesTable extends CaptureAccountRules
    with TableInfo<$CaptureAccountRulesTable, CaptureAccountRuleRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CaptureAccountRulesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _aliasPatternMeta =
      const VerificationMeta('aliasPattern');
  @override
  late final GeneratedColumn<String> aliasPattern = GeneratedColumn<String>(
      'alias_pattern', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 120),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _matchTargetMeta =
      const VerificationMeta('matchTarget');
  @override
  late final GeneratedColumn<String> matchTarget = GeneratedColumn<String>(
      'match_target', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('any'));
  static const VerificationMeta _accountIdMeta =
      const VerificationMeta('accountId');
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
      'account_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _priorityMeta =
      const VerificationMeta('priority');
  @override
  late final GeneratedColumn<int> priority = GeneratedColumn<int>(
      'priority', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _isActiveMeta =
      const VerificationMeta('isActive');
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
      'is_active', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_active" IN (0, 1))'),
      defaultValue: const Constant(true));
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>('created_at', aliasedName, false,
              type: DriftSqlType.int, requiredDuringInsert: true)
          .withConverter<DateTime>(
              $CaptureAccountRulesTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>('updated_at', aliasedName, false,
              type: DriftSqlType.int, requiredDuringInsert: true)
          .withConverter<DateTime>(
              $CaptureAccountRulesTable.$converterupdatedAt);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        aliasPattern,
        matchTarget,
        accountId,
        priority,
        isActive,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'capture_account_rules';
  @override
  VerificationContext validateIntegrity(
      Insertable<CaptureAccountRuleRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('alias_pattern')) {
      context.handle(
          _aliasPatternMeta,
          aliasPattern.isAcceptableOrUnknown(
              data['alias_pattern']!, _aliasPatternMeta));
    } else if (isInserting) {
      context.missing(_aliasPatternMeta);
    }
    if (data.containsKey('match_target')) {
      context.handle(
          _matchTargetMeta,
          matchTarget.isAcceptableOrUnknown(
              data['match_target']!, _matchTargetMeta));
    }
    if (data.containsKey('account_id')) {
      context.handle(_accountIdMeta,
          accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta));
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('priority')) {
      context.handle(_priorityMeta,
          priority.isAcceptableOrUnknown(data['priority']!, _priorityMeta));
    }
    if (data.containsKey('is_active')) {
      context.handle(_isActiveMeta,
          isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CaptureAccountRuleRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CaptureAccountRuleRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      aliasPattern: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}alias_pattern'])!,
      matchTarget: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}match_target'])!,
      accountId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}account_id'])!,
      priority: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}priority'])!,
      isActive: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_active'])!,
      createdAt: $CaptureAccountRulesTable.$convertercreatedAt.fromSql(
          attachedDatabase.typeMapping
              .read(DriftSqlType.int, data['${effectivePrefix}created_at'])!),
      updatedAt: $CaptureAccountRulesTable.$converterupdatedAt.fromSql(
          attachedDatabase.typeMapping
              .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!),
    );
  }

  @override
  $CaptureAccountRulesTable createAlias(String alias) {
    return $CaptureAccountRulesTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const EpochMillisConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const EpochMillisConverter();
}

class CaptureAccountRuleRow extends DataClass
    implements Insertable<CaptureAccountRuleRow> {
  final String id;
  final String aliasPattern;

  /// One of: 'any', 'package', 'text'.
  final String matchTarget;
  final String accountId;
  final int priority;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
  const CaptureAccountRuleRow(
      {required this.id,
      required this.aliasPattern,
      required this.matchTarget,
      required this.accountId,
      required this.priority,
      required this.isActive,
      required this.createdAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['alias_pattern'] = Variable<String>(aliasPattern);
    map['match_target'] = Variable<String>(matchTarget);
    map['account_id'] = Variable<String>(accountId);
    map['priority'] = Variable<int>(priority);
    map['is_active'] = Variable<bool>(isActive);
    {
      map['created_at'] = Variable<int>(
          $CaptureAccountRulesTable.$convertercreatedAt.toSql(createdAt));
    }
    {
      map['updated_at'] = Variable<int>(
          $CaptureAccountRulesTable.$converterupdatedAt.toSql(updatedAt));
    }
    return map;
  }

  CaptureAccountRulesCompanion toCompanion(bool nullToAbsent) {
    return CaptureAccountRulesCompanion(
      id: Value(id),
      aliasPattern: Value(aliasPattern),
      matchTarget: Value(matchTarget),
      accountId: Value(accountId),
      priority: Value(priority),
      isActive: Value(isActive),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory CaptureAccountRuleRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CaptureAccountRuleRow(
      id: serializer.fromJson<String>(json['id']),
      aliasPattern: serializer.fromJson<String>(json['aliasPattern']),
      matchTarget: serializer.fromJson<String>(json['matchTarget']),
      accountId: serializer.fromJson<String>(json['accountId']),
      priority: serializer.fromJson<int>(json['priority']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'aliasPattern': serializer.toJson<String>(aliasPattern),
      'matchTarget': serializer.toJson<String>(matchTarget),
      'accountId': serializer.toJson<String>(accountId),
      'priority': serializer.toJson<int>(priority),
      'isActive': serializer.toJson<bool>(isActive),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CaptureAccountRuleRow copyWith(
          {String? id,
          String? aliasPattern,
          String? matchTarget,
          String? accountId,
          int? priority,
          bool? isActive,
          DateTime? createdAt,
          DateTime? updatedAt}) =>
      CaptureAccountRuleRow(
        id: id ?? this.id,
        aliasPattern: aliasPattern ?? this.aliasPattern,
        matchTarget: matchTarget ?? this.matchTarget,
        accountId: accountId ?? this.accountId,
        priority: priority ?? this.priority,
        isActive: isActive ?? this.isActive,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  CaptureAccountRuleRow copyWithCompanion(CaptureAccountRulesCompanion data) {
    return CaptureAccountRuleRow(
      id: data.id.present ? data.id.value : this.id,
      aliasPattern: data.aliasPattern.present
          ? data.aliasPattern.value
          : this.aliasPattern,
      matchTarget:
          data.matchTarget.present ? data.matchTarget.value : this.matchTarget,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      priority: data.priority.present ? data.priority.value : this.priority,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CaptureAccountRuleRow(')
          ..write('id: $id, ')
          ..write('aliasPattern: $aliasPattern, ')
          ..write('matchTarget: $matchTarget, ')
          ..write('accountId: $accountId, ')
          ..write('priority: $priority, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, aliasPattern, matchTarget, accountId,
      priority, isActive, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CaptureAccountRuleRow &&
          other.id == this.id &&
          other.aliasPattern == this.aliasPattern &&
          other.matchTarget == this.matchTarget &&
          other.accountId == this.accountId &&
          other.priority == this.priority &&
          other.isActive == this.isActive &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class CaptureAccountRulesCompanion
    extends UpdateCompanion<CaptureAccountRuleRow> {
  final Value<String> id;
  final Value<String> aliasPattern;
  final Value<String> matchTarget;
  final Value<String> accountId;
  final Value<int> priority;
  final Value<bool> isActive;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const CaptureAccountRulesCompanion({
    this.id = const Value.absent(),
    this.aliasPattern = const Value.absent(),
    this.matchTarget = const Value.absent(),
    this.accountId = const Value.absent(),
    this.priority = const Value.absent(),
    this.isActive = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CaptureAccountRulesCompanion.insert({
    required String id,
    required String aliasPattern,
    this.matchTarget = const Value.absent(),
    required String accountId,
    this.priority = const Value.absent(),
    this.isActive = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        aliasPattern = Value(aliasPattern),
        accountId = Value(accountId),
        createdAt = Value(createdAt),
        updatedAt = Value(updatedAt);
  static Insertable<CaptureAccountRuleRow> custom({
    Expression<String>? id,
    Expression<String>? aliasPattern,
    Expression<String>? matchTarget,
    Expression<String>? accountId,
    Expression<int>? priority,
    Expression<bool>? isActive,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (aliasPattern != null) 'alias_pattern': aliasPattern,
      if (matchTarget != null) 'match_target': matchTarget,
      if (accountId != null) 'account_id': accountId,
      if (priority != null) 'priority': priority,
      if (isActive != null) 'is_active': isActive,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CaptureAccountRulesCompanion copyWith(
      {Value<String>? id,
      Value<String>? aliasPattern,
      Value<String>? matchTarget,
      Value<String>? accountId,
      Value<int>? priority,
      Value<bool>? isActive,
      Value<DateTime>? createdAt,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return CaptureAccountRulesCompanion(
      id: id ?? this.id,
      aliasPattern: aliasPattern ?? this.aliasPattern,
      matchTarget: matchTarget ?? this.matchTarget,
      accountId: accountId ?? this.accountId,
      priority: priority ?? this.priority,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (aliasPattern.present) {
      map['alias_pattern'] = Variable<String>(aliasPattern.value);
    }
    if (matchTarget.present) {
      map['match_target'] = Variable<String>(matchTarget.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (priority.present) {
      map['priority'] = Variable<int>(priority.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
          $CaptureAccountRulesTable.$convertercreatedAt.toSql(createdAt.value));
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
          $CaptureAccountRulesTable.$converterupdatedAt.toSql(updatedAt.value));
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CaptureAccountRulesCompanion(')
          ..write('id: $id, ')
          ..write('aliasPattern: $aliasPattern, ')
          ..write('matchTarget: $matchTarget, ')
          ..write('accountId: $accountId, ')
          ..write('priority: $priority, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CaptureCategoryRulesTable extends CaptureCategoryRules
    with TableInfo<$CaptureCategoryRulesTable, CaptureCategoryRuleRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CaptureCategoryRulesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _keywordPatternMeta =
      const VerificationMeta('keywordPattern');
  @override
  late final GeneratedColumn<String> keywordPattern = GeneratedColumn<String>(
      'keyword_pattern', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 120),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _categoryIdMeta =
      const VerificationMeta('categoryId');
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
      'category_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _priorityMeta =
      const VerificationMeta('priority');
  @override
  late final GeneratedColumn<int> priority = GeneratedColumn<int>(
      'priority', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _isActiveMeta =
      const VerificationMeta('isActive');
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
      'is_active', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_active" IN (0, 1))'),
      defaultValue: const Constant(true));
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>('created_at', aliasedName, false,
              type: DriftSqlType.int, requiredDuringInsert: true)
          .withConverter<DateTime>(
              $CaptureCategoryRulesTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>('updated_at', aliasedName, false,
              type: DriftSqlType.int, requiredDuringInsert: true)
          .withConverter<DateTime>(
              $CaptureCategoryRulesTable.$converterupdatedAt);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        keywordPattern,
        categoryId,
        priority,
        isActive,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'capture_category_rules';
  @override
  VerificationContext validateIntegrity(
      Insertable<CaptureCategoryRuleRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('keyword_pattern')) {
      context.handle(
          _keywordPatternMeta,
          keywordPattern.isAcceptableOrUnknown(
              data['keyword_pattern']!, _keywordPatternMeta));
    } else if (isInserting) {
      context.missing(_keywordPatternMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
          _categoryIdMeta,
          categoryId.isAcceptableOrUnknown(
              data['category_id']!, _categoryIdMeta));
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    if (data.containsKey('priority')) {
      context.handle(_priorityMeta,
          priority.isAcceptableOrUnknown(data['priority']!, _priorityMeta));
    }
    if (data.containsKey('is_active')) {
      context.handle(_isActiveMeta,
          isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CaptureCategoryRuleRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CaptureCategoryRuleRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      keywordPattern: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}keyword_pattern'])!,
      categoryId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}category_id'])!,
      priority: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}priority'])!,
      isActive: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_active'])!,
      createdAt: $CaptureCategoryRulesTable.$convertercreatedAt.fromSql(
          attachedDatabase.typeMapping
              .read(DriftSqlType.int, data['${effectivePrefix}created_at'])!),
      updatedAt: $CaptureCategoryRulesTable.$converterupdatedAt.fromSql(
          attachedDatabase.typeMapping
              .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!),
    );
  }

  @override
  $CaptureCategoryRulesTable createAlias(String alias) {
    return $CaptureCategoryRulesTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const EpochMillisConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const EpochMillisConverter();
}

class CaptureCategoryRuleRow extends DataClass
    implements Insertable<CaptureCategoryRuleRow> {
  final String id;
  final String keywordPattern;
  final String categoryId;
  final int priority;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
  const CaptureCategoryRuleRow(
      {required this.id,
      required this.keywordPattern,
      required this.categoryId,
      required this.priority,
      required this.isActive,
      required this.createdAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['keyword_pattern'] = Variable<String>(keywordPattern);
    map['category_id'] = Variable<String>(categoryId);
    map['priority'] = Variable<int>(priority);
    map['is_active'] = Variable<bool>(isActive);
    {
      map['created_at'] = Variable<int>(
          $CaptureCategoryRulesTable.$convertercreatedAt.toSql(createdAt));
    }
    {
      map['updated_at'] = Variable<int>(
          $CaptureCategoryRulesTable.$converterupdatedAt.toSql(updatedAt));
    }
    return map;
  }

  CaptureCategoryRulesCompanion toCompanion(bool nullToAbsent) {
    return CaptureCategoryRulesCompanion(
      id: Value(id),
      keywordPattern: Value(keywordPattern),
      categoryId: Value(categoryId),
      priority: Value(priority),
      isActive: Value(isActive),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory CaptureCategoryRuleRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CaptureCategoryRuleRow(
      id: serializer.fromJson<String>(json['id']),
      keywordPattern: serializer.fromJson<String>(json['keywordPattern']),
      categoryId: serializer.fromJson<String>(json['categoryId']),
      priority: serializer.fromJson<int>(json['priority']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'keywordPattern': serializer.toJson<String>(keywordPattern),
      'categoryId': serializer.toJson<String>(categoryId),
      'priority': serializer.toJson<int>(priority),
      'isActive': serializer.toJson<bool>(isActive),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CaptureCategoryRuleRow copyWith(
          {String? id,
          String? keywordPattern,
          String? categoryId,
          int? priority,
          bool? isActive,
          DateTime? createdAt,
          DateTime? updatedAt}) =>
      CaptureCategoryRuleRow(
        id: id ?? this.id,
        keywordPattern: keywordPattern ?? this.keywordPattern,
        categoryId: categoryId ?? this.categoryId,
        priority: priority ?? this.priority,
        isActive: isActive ?? this.isActive,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  CaptureCategoryRuleRow copyWithCompanion(CaptureCategoryRulesCompanion data) {
    return CaptureCategoryRuleRow(
      id: data.id.present ? data.id.value : this.id,
      keywordPattern: data.keywordPattern.present
          ? data.keywordPattern.value
          : this.keywordPattern,
      categoryId:
          data.categoryId.present ? data.categoryId.value : this.categoryId,
      priority: data.priority.present ? data.priority.value : this.priority,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CaptureCategoryRuleRow(')
          ..write('id: $id, ')
          ..write('keywordPattern: $keywordPattern, ')
          ..write('categoryId: $categoryId, ')
          ..write('priority: $priority, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id, keywordPattern, categoryId, priority, isActive, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CaptureCategoryRuleRow &&
          other.id == this.id &&
          other.keywordPattern == this.keywordPattern &&
          other.categoryId == this.categoryId &&
          other.priority == this.priority &&
          other.isActive == this.isActive &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class CaptureCategoryRulesCompanion
    extends UpdateCompanion<CaptureCategoryRuleRow> {
  final Value<String> id;
  final Value<String> keywordPattern;
  final Value<String> categoryId;
  final Value<int> priority;
  final Value<bool> isActive;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const CaptureCategoryRulesCompanion({
    this.id = const Value.absent(),
    this.keywordPattern = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.priority = const Value.absent(),
    this.isActive = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CaptureCategoryRulesCompanion.insert({
    required String id,
    required String keywordPattern,
    required String categoryId,
    this.priority = const Value.absent(),
    this.isActive = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        keywordPattern = Value(keywordPattern),
        categoryId = Value(categoryId),
        createdAt = Value(createdAt),
        updatedAt = Value(updatedAt);
  static Insertable<CaptureCategoryRuleRow> custom({
    Expression<String>? id,
    Expression<String>? keywordPattern,
    Expression<String>? categoryId,
    Expression<int>? priority,
    Expression<bool>? isActive,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (keywordPattern != null) 'keyword_pattern': keywordPattern,
      if (categoryId != null) 'category_id': categoryId,
      if (priority != null) 'priority': priority,
      if (isActive != null) 'is_active': isActive,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CaptureCategoryRulesCompanion copyWith(
      {Value<String>? id,
      Value<String>? keywordPattern,
      Value<String>? categoryId,
      Value<int>? priority,
      Value<bool>? isActive,
      Value<DateTime>? createdAt,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return CaptureCategoryRulesCompanion(
      id: id ?? this.id,
      keywordPattern: keywordPattern ?? this.keywordPattern,
      categoryId: categoryId ?? this.categoryId,
      priority: priority ?? this.priority,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (keywordPattern.present) {
      map['keyword_pattern'] = Variable<String>(keywordPattern.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (priority.present) {
      map['priority'] = Variable<int>(priority.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>($CaptureCategoryRulesTable
          .$convertercreatedAt
          .toSql(createdAt.value));
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>($CaptureCategoryRulesTable
          .$converterupdatedAt
          .toSql(updatedAt.value));
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CaptureCategoryRulesCompanion(')
          ..write('id: $id, ')
          ..write('keywordPattern: $keywordPattern, ')
          ..write('categoryId: $categoryId, ')
          ..write('priority: $priority, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CapturedNotificationsTable extends CapturedNotifications
    with TableInfo<$CapturedNotificationsTable, CapturedNotificationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CapturedNotificationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _sourceTypeMeta =
      const VerificationMeta('sourceType');
  @override
  late final GeneratedColumn<String> sourceType = GeneratedColumn<String>(
      'source_type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _packageNameMeta =
      const VerificationMeta('packageName');
  @override
  late final GeneratedColumn<String> packageName = GeneratedColumn<String>(
      'package_name', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _appTitleMeta =
      const VerificationMeta('appTitle');
  @override
  late final GeneratedColumn<String> appTitle = GeneratedColumn<String>(
      'app_title', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _rawTextMeta =
      const VerificationMeta('rawText');
  @override
  late final GeneratedColumn<String> rawText = GeneratedColumn<String>(
      'raw_text', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _detectedTxTypeMeta =
      const VerificationMeta('detectedTxType');
  @override
  late final GeneratedColumn<String> detectedTxType = GeneratedColumn<String>(
      'detected_tx_type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _amountMinorMeta =
      const VerificationMeta('amountMinor');
  @override
  late final GeneratedColumn<int> amountMinor = GeneratedColumn<int>(
      'amount_minor', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _currencyMeta =
      const VerificationMeta('currency');
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
      'currency', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 3, maxTextLength: 6),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _merchantMeta =
      const VerificationMeta('merchant');
  @override
  late final GeneratedColumn<String> merchant = GeneratedColumn<String>(
      'merchant', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _matchedAccountIdMeta =
      const VerificationMeta('matchedAccountId');
  @override
  late final GeneratedColumn<String> matchedAccountId = GeneratedColumn<String>(
      'matched_account_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _matchedCategoryIdMeta =
      const VerificationMeta('matchedCategoryId');
  @override
  late final GeneratedColumn<String> matchedCategoryId =
      GeneratedColumn<String>('matched_category_id', aliasedName, true,
          type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _fromAccountIdMeta =
      const VerificationMeta('fromAccountId');
  @override
  late final GeneratedColumn<String> fromAccountId = GeneratedColumn<String>(
      'from_account_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('pending'));
  static const VerificationMeta _postedTransactionIdMeta =
      const VerificationMeta('postedTransactionId');
  @override
  late final GeneratedColumn<String> postedTransactionId =
      GeneratedColumn<String>('posted_transaction_id', aliasedName, true,
          type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _dedupKeyMeta =
      const VerificationMeta('dedupKey');
  @override
  late final GeneratedColumn<String> dedupKey = GeneratedColumn<String>(
      'dedup_key', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> receivedAt =
      GeneratedColumn<int>('received_at', aliasedName, false,
              type: DriftSqlType.int, requiredDuringInsert: true)
          .withConverter<DateTime>(
              $CapturedNotificationsTable.$converterreceivedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>('created_at', aliasedName, false,
              type: DriftSqlType.int, requiredDuringInsert: true)
          .withConverter<DateTime>(
              $CapturedNotificationsTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>('updated_at', aliasedName, false,
              type: DriftSqlType.int, requiredDuringInsert: true)
          .withConverter<DateTime>(
              $CapturedNotificationsTable.$converterupdatedAt);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        sourceType,
        packageName,
        appTitle,
        rawText,
        detectedTxType,
        amountMinor,
        currency,
        merchant,
        matchedAccountId,
        matchedCategoryId,
        fromAccountId,
        status,
        postedTransactionId,
        dedupKey,
        receivedAt,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'captured_notifications';
  @override
  VerificationContext validateIntegrity(
      Insertable<CapturedNotificationRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('source_type')) {
      context.handle(
          _sourceTypeMeta,
          sourceType.isAcceptableOrUnknown(
              data['source_type']!, _sourceTypeMeta));
    } else if (isInserting) {
      context.missing(_sourceTypeMeta);
    }
    if (data.containsKey('package_name')) {
      context.handle(
          _packageNameMeta,
          packageName.isAcceptableOrUnknown(
              data['package_name']!, _packageNameMeta));
    }
    if (data.containsKey('app_title')) {
      context.handle(_appTitleMeta,
          appTitle.isAcceptableOrUnknown(data['app_title']!, _appTitleMeta));
    }
    if (data.containsKey('raw_text')) {
      context.handle(_rawTextMeta,
          rawText.isAcceptableOrUnknown(data['raw_text']!, _rawTextMeta));
    } else if (isInserting) {
      context.missing(_rawTextMeta);
    }
    if (data.containsKey('detected_tx_type')) {
      context.handle(
          _detectedTxTypeMeta,
          detectedTxType.isAcceptableOrUnknown(
              data['detected_tx_type']!, _detectedTxTypeMeta));
    } else if (isInserting) {
      context.missing(_detectedTxTypeMeta);
    }
    if (data.containsKey('amount_minor')) {
      context.handle(
          _amountMinorMeta,
          amountMinor.isAcceptableOrUnknown(
              data['amount_minor']!, _amountMinorMeta));
    } else if (isInserting) {
      context.missing(_amountMinorMeta);
    }
    if (data.containsKey('currency')) {
      context.handle(_currencyMeta,
          currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta));
    } else if (isInserting) {
      context.missing(_currencyMeta);
    }
    if (data.containsKey('merchant')) {
      context.handle(_merchantMeta,
          merchant.isAcceptableOrUnknown(data['merchant']!, _merchantMeta));
    }
    if (data.containsKey('matched_account_id')) {
      context.handle(
          _matchedAccountIdMeta,
          matchedAccountId.isAcceptableOrUnknown(
              data['matched_account_id']!, _matchedAccountIdMeta));
    }
    if (data.containsKey('matched_category_id')) {
      context.handle(
          _matchedCategoryIdMeta,
          matchedCategoryId.isAcceptableOrUnknown(
              data['matched_category_id']!, _matchedCategoryIdMeta));
    }
    if (data.containsKey('from_account_id')) {
      context.handle(
          _fromAccountIdMeta,
          fromAccountId.isAcceptableOrUnknown(
              data['from_account_id']!, _fromAccountIdMeta));
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('posted_transaction_id')) {
      context.handle(
          _postedTransactionIdMeta,
          postedTransactionId.isAcceptableOrUnknown(
              data['posted_transaction_id']!, _postedTransactionIdMeta));
    }
    if (data.containsKey('dedup_key')) {
      context.handle(_dedupKeyMeta,
          dedupKey.isAcceptableOrUnknown(data['dedup_key']!, _dedupKeyMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CapturedNotificationRow map(Map<String, dynamic> data,
      {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CapturedNotificationRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      sourceType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}source_type'])!,
      packageName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}package_name']),
      appTitle: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}app_title']),
      rawText: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}raw_text'])!,
      detectedTxType: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}detected_tx_type'])!,
      amountMinor: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}amount_minor'])!,
      currency: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}currency'])!,
      merchant: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}merchant'])!,
      matchedAccountId: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}matched_account_id']),
      matchedCategoryId: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}matched_category_id']),
      fromAccountId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}from_account_id']),
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      postedTransactionId: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}posted_transaction_id']),
      dedupKey: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}dedup_key']),
      receivedAt: $CapturedNotificationsTable.$converterreceivedAt.fromSql(
          attachedDatabase.typeMapping
              .read(DriftSqlType.int, data['${effectivePrefix}received_at'])!),
      createdAt: $CapturedNotificationsTable.$convertercreatedAt.fromSql(
          attachedDatabase.typeMapping
              .read(DriftSqlType.int, data['${effectivePrefix}created_at'])!),
      updatedAt: $CapturedNotificationsTable.$converterupdatedAt.fromSql(
          attachedDatabase.typeMapping
              .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!),
    );
  }

  @override
  $CapturedNotificationsTable createAlias(String alias) {
    return $CapturedNotificationsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterreceivedAt =
      const EpochMillisConverter();
  static TypeConverter<DateTime, int> $convertercreatedAt =
      const EpochMillisConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const EpochMillisConverter();
}

class CapturedNotificationRow extends DataClass
    implements Insertable<CapturedNotificationRow> {
  final String id;

  /// One of: 'android_notification', 'paste', 'share'.
  final String sourceType;
  final String? packageName;
  final String? appTitle;
  final String rawText;

  /// One of: 'withdrawal', 'deposit', 'top_up', 'account_transfer'.
  final String detectedTxType;
  final int amountMinor;
  final String currency;
  final String merchant;
  final String? matchedAccountId;
  final String? matchedCategoryId;
  final String? fromAccountId;

  /// One of: 'pending', 'posted', 'ignored'.
  final String status;
  final String? postedTransactionId;
  final String? dedupKey;
  final DateTime receivedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  const CapturedNotificationRow(
      {required this.id,
      required this.sourceType,
      this.packageName,
      this.appTitle,
      required this.rawText,
      required this.detectedTxType,
      required this.amountMinor,
      required this.currency,
      required this.merchant,
      this.matchedAccountId,
      this.matchedCategoryId,
      this.fromAccountId,
      required this.status,
      this.postedTransactionId,
      this.dedupKey,
      required this.receivedAt,
      required this.createdAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['source_type'] = Variable<String>(sourceType);
    if (!nullToAbsent || packageName != null) {
      map['package_name'] = Variable<String>(packageName);
    }
    if (!nullToAbsent || appTitle != null) {
      map['app_title'] = Variable<String>(appTitle);
    }
    map['raw_text'] = Variable<String>(rawText);
    map['detected_tx_type'] = Variable<String>(detectedTxType);
    map['amount_minor'] = Variable<int>(amountMinor);
    map['currency'] = Variable<String>(currency);
    map['merchant'] = Variable<String>(merchant);
    if (!nullToAbsent || matchedAccountId != null) {
      map['matched_account_id'] = Variable<String>(matchedAccountId);
    }
    if (!nullToAbsent || matchedCategoryId != null) {
      map['matched_category_id'] = Variable<String>(matchedCategoryId);
    }
    if (!nullToAbsent || fromAccountId != null) {
      map['from_account_id'] = Variable<String>(fromAccountId);
    }
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || postedTransactionId != null) {
      map['posted_transaction_id'] = Variable<String>(postedTransactionId);
    }
    if (!nullToAbsent || dedupKey != null) {
      map['dedup_key'] = Variable<String>(dedupKey);
    }
    {
      map['received_at'] = Variable<int>(
          $CapturedNotificationsTable.$converterreceivedAt.toSql(receivedAt));
    }
    {
      map['created_at'] = Variable<int>(
          $CapturedNotificationsTable.$convertercreatedAt.toSql(createdAt));
    }
    {
      map['updated_at'] = Variable<int>(
          $CapturedNotificationsTable.$converterupdatedAt.toSql(updatedAt));
    }
    return map;
  }

  CapturedNotificationsCompanion toCompanion(bool nullToAbsent) {
    return CapturedNotificationsCompanion(
      id: Value(id),
      sourceType: Value(sourceType),
      packageName: packageName == null && nullToAbsent
          ? const Value.absent()
          : Value(packageName),
      appTitle: appTitle == null && nullToAbsent
          ? const Value.absent()
          : Value(appTitle),
      rawText: Value(rawText),
      detectedTxType: Value(detectedTxType),
      amountMinor: Value(amountMinor),
      currency: Value(currency),
      merchant: Value(merchant),
      matchedAccountId: matchedAccountId == null && nullToAbsent
          ? const Value.absent()
          : Value(matchedAccountId),
      matchedCategoryId: matchedCategoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(matchedCategoryId),
      fromAccountId: fromAccountId == null && nullToAbsent
          ? const Value.absent()
          : Value(fromAccountId),
      status: Value(status),
      postedTransactionId: postedTransactionId == null && nullToAbsent
          ? const Value.absent()
          : Value(postedTransactionId),
      dedupKey: dedupKey == null && nullToAbsent
          ? const Value.absent()
          : Value(dedupKey),
      receivedAt: Value(receivedAt),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory CapturedNotificationRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CapturedNotificationRow(
      id: serializer.fromJson<String>(json['id']),
      sourceType: serializer.fromJson<String>(json['sourceType']),
      packageName: serializer.fromJson<String?>(json['packageName']),
      appTitle: serializer.fromJson<String?>(json['appTitle']),
      rawText: serializer.fromJson<String>(json['rawText']),
      detectedTxType: serializer.fromJson<String>(json['detectedTxType']),
      amountMinor: serializer.fromJson<int>(json['amountMinor']),
      currency: serializer.fromJson<String>(json['currency']),
      merchant: serializer.fromJson<String>(json['merchant']),
      matchedAccountId: serializer.fromJson<String?>(json['matchedAccountId']),
      matchedCategoryId:
          serializer.fromJson<String?>(json['matchedCategoryId']),
      fromAccountId: serializer.fromJson<String?>(json['fromAccountId']),
      status: serializer.fromJson<String>(json['status']),
      postedTransactionId:
          serializer.fromJson<String?>(json['postedTransactionId']),
      dedupKey: serializer.fromJson<String?>(json['dedupKey']),
      receivedAt: serializer.fromJson<DateTime>(json['receivedAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'sourceType': serializer.toJson<String>(sourceType),
      'packageName': serializer.toJson<String?>(packageName),
      'appTitle': serializer.toJson<String?>(appTitle),
      'rawText': serializer.toJson<String>(rawText),
      'detectedTxType': serializer.toJson<String>(detectedTxType),
      'amountMinor': serializer.toJson<int>(amountMinor),
      'currency': serializer.toJson<String>(currency),
      'merchant': serializer.toJson<String>(merchant),
      'matchedAccountId': serializer.toJson<String?>(matchedAccountId),
      'matchedCategoryId': serializer.toJson<String?>(matchedCategoryId),
      'fromAccountId': serializer.toJson<String?>(fromAccountId),
      'status': serializer.toJson<String>(status),
      'postedTransactionId': serializer.toJson<String?>(postedTransactionId),
      'dedupKey': serializer.toJson<String?>(dedupKey),
      'receivedAt': serializer.toJson<DateTime>(receivedAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CapturedNotificationRow copyWith(
          {String? id,
          String? sourceType,
          Value<String?> packageName = const Value.absent(),
          Value<String?> appTitle = const Value.absent(),
          String? rawText,
          String? detectedTxType,
          int? amountMinor,
          String? currency,
          String? merchant,
          Value<String?> matchedAccountId = const Value.absent(),
          Value<String?> matchedCategoryId = const Value.absent(),
          Value<String?> fromAccountId = const Value.absent(),
          String? status,
          Value<String?> postedTransactionId = const Value.absent(),
          Value<String?> dedupKey = const Value.absent(),
          DateTime? receivedAt,
          DateTime? createdAt,
          DateTime? updatedAt}) =>
      CapturedNotificationRow(
        id: id ?? this.id,
        sourceType: sourceType ?? this.sourceType,
        packageName: packageName.present ? packageName.value : this.packageName,
        appTitle: appTitle.present ? appTitle.value : this.appTitle,
        rawText: rawText ?? this.rawText,
        detectedTxType: detectedTxType ?? this.detectedTxType,
        amountMinor: amountMinor ?? this.amountMinor,
        currency: currency ?? this.currency,
        merchant: merchant ?? this.merchant,
        matchedAccountId: matchedAccountId.present
            ? matchedAccountId.value
            : this.matchedAccountId,
        matchedCategoryId: matchedCategoryId.present
            ? matchedCategoryId.value
            : this.matchedCategoryId,
        fromAccountId:
            fromAccountId.present ? fromAccountId.value : this.fromAccountId,
        status: status ?? this.status,
        postedTransactionId: postedTransactionId.present
            ? postedTransactionId.value
            : this.postedTransactionId,
        dedupKey: dedupKey.present ? dedupKey.value : this.dedupKey,
        receivedAt: receivedAt ?? this.receivedAt,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  CapturedNotificationRow copyWithCompanion(
      CapturedNotificationsCompanion data) {
    return CapturedNotificationRow(
      id: data.id.present ? data.id.value : this.id,
      sourceType:
          data.sourceType.present ? data.sourceType.value : this.sourceType,
      packageName:
          data.packageName.present ? data.packageName.value : this.packageName,
      appTitle: data.appTitle.present ? data.appTitle.value : this.appTitle,
      rawText: data.rawText.present ? data.rawText.value : this.rawText,
      detectedTxType: data.detectedTxType.present
          ? data.detectedTxType.value
          : this.detectedTxType,
      amountMinor:
          data.amountMinor.present ? data.amountMinor.value : this.amountMinor,
      currency: data.currency.present ? data.currency.value : this.currency,
      merchant: data.merchant.present ? data.merchant.value : this.merchant,
      matchedAccountId: data.matchedAccountId.present
          ? data.matchedAccountId.value
          : this.matchedAccountId,
      matchedCategoryId: data.matchedCategoryId.present
          ? data.matchedCategoryId.value
          : this.matchedCategoryId,
      fromAccountId: data.fromAccountId.present
          ? data.fromAccountId.value
          : this.fromAccountId,
      status: data.status.present ? data.status.value : this.status,
      postedTransactionId: data.postedTransactionId.present
          ? data.postedTransactionId.value
          : this.postedTransactionId,
      dedupKey: data.dedupKey.present ? data.dedupKey.value : this.dedupKey,
      receivedAt:
          data.receivedAt.present ? data.receivedAt.value : this.receivedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CapturedNotificationRow(')
          ..write('id: $id, ')
          ..write('sourceType: $sourceType, ')
          ..write('packageName: $packageName, ')
          ..write('appTitle: $appTitle, ')
          ..write('rawText: $rawText, ')
          ..write('detectedTxType: $detectedTxType, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('currency: $currency, ')
          ..write('merchant: $merchant, ')
          ..write('matchedAccountId: $matchedAccountId, ')
          ..write('matchedCategoryId: $matchedCategoryId, ')
          ..write('fromAccountId: $fromAccountId, ')
          ..write('status: $status, ')
          ..write('postedTransactionId: $postedTransactionId, ')
          ..write('dedupKey: $dedupKey, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      sourceType,
      packageName,
      appTitle,
      rawText,
      detectedTxType,
      amountMinor,
      currency,
      merchant,
      matchedAccountId,
      matchedCategoryId,
      fromAccountId,
      status,
      postedTransactionId,
      dedupKey,
      receivedAt,
      createdAt,
      updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CapturedNotificationRow &&
          other.id == this.id &&
          other.sourceType == this.sourceType &&
          other.packageName == this.packageName &&
          other.appTitle == this.appTitle &&
          other.rawText == this.rawText &&
          other.detectedTxType == this.detectedTxType &&
          other.amountMinor == this.amountMinor &&
          other.currency == this.currency &&
          other.merchant == this.merchant &&
          other.matchedAccountId == this.matchedAccountId &&
          other.matchedCategoryId == this.matchedCategoryId &&
          other.fromAccountId == this.fromAccountId &&
          other.status == this.status &&
          other.postedTransactionId == this.postedTransactionId &&
          other.dedupKey == this.dedupKey &&
          other.receivedAt == this.receivedAt &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class CapturedNotificationsCompanion
    extends UpdateCompanion<CapturedNotificationRow> {
  final Value<String> id;
  final Value<String> sourceType;
  final Value<String?> packageName;
  final Value<String?> appTitle;
  final Value<String> rawText;
  final Value<String> detectedTxType;
  final Value<int> amountMinor;
  final Value<String> currency;
  final Value<String> merchant;
  final Value<String?> matchedAccountId;
  final Value<String?> matchedCategoryId;
  final Value<String?> fromAccountId;
  final Value<String> status;
  final Value<String?> postedTransactionId;
  final Value<String?> dedupKey;
  final Value<DateTime> receivedAt;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const CapturedNotificationsCompanion({
    this.id = const Value.absent(),
    this.sourceType = const Value.absent(),
    this.packageName = const Value.absent(),
    this.appTitle = const Value.absent(),
    this.rawText = const Value.absent(),
    this.detectedTxType = const Value.absent(),
    this.amountMinor = const Value.absent(),
    this.currency = const Value.absent(),
    this.merchant = const Value.absent(),
    this.matchedAccountId = const Value.absent(),
    this.matchedCategoryId = const Value.absent(),
    this.fromAccountId = const Value.absent(),
    this.status = const Value.absent(),
    this.postedTransactionId = const Value.absent(),
    this.dedupKey = const Value.absent(),
    this.receivedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CapturedNotificationsCompanion.insert({
    required String id,
    required String sourceType,
    this.packageName = const Value.absent(),
    this.appTitle = const Value.absent(),
    required String rawText,
    required String detectedTxType,
    required int amountMinor,
    required String currency,
    this.merchant = const Value.absent(),
    this.matchedAccountId = const Value.absent(),
    this.matchedCategoryId = const Value.absent(),
    this.fromAccountId = const Value.absent(),
    this.status = const Value.absent(),
    this.postedTransactionId = const Value.absent(),
    this.dedupKey = const Value.absent(),
    required DateTime receivedAt,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        sourceType = Value(sourceType),
        rawText = Value(rawText),
        detectedTxType = Value(detectedTxType),
        amountMinor = Value(amountMinor),
        currency = Value(currency),
        receivedAt = Value(receivedAt),
        createdAt = Value(createdAt),
        updatedAt = Value(updatedAt);
  static Insertable<CapturedNotificationRow> custom({
    Expression<String>? id,
    Expression<String>? sourceType,
    Expression<String>? packageName,
    Expression<String>? appTitle,
    Expression<String>? rawText,
    Expression<String>? detectedTxType,
    Expression<int>? amountMinor,
    Expression<String>? currency,
    Expression<String>? merchant,
    Expression<String>? matchedAccountId,
    Expression<String>? matchedCategoryId,
    Expression<String>? fromAccountId,
    Expression<String>? status,
    Expression<String>? postedTransactionId,
    Expression<String>? dedupKey,
    Expression<int>? receivedAt,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sourceType != null) 'source_type': sourceType,
      if (packageName != null) 'package_name': packageName,
      if (appTitle != null) 'app_title': appTitle,
      if (rawText != null) 'raw_text': rawText,
      if (detectedTxType != null) 'detected_tx_type': detectedTxType,
      if (amountMinor != null) 'amount_minor': amountMinor,
      if (currency != null) 'currency': currency,
      if (merchant != null) 'merchant': merchant,
      if (matchedAccountId != null) 'matched_account_id': matchedAccountId,
      if (matchedCategoryId != null) 'matched_category_id': matchedCategoryId,
      if (fromAccountId != null) 'from_account_id': fromAccountId,
      if (status != null) 'status': status,
      if (postedTransactionId != null)
        'posted_transaction_id': postedTransactionId,
      if (dedupKey != null) 'dedup_key': dedupKey,
      if (receivedAt != null) 'received_at': receivedAt,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CapturedNotificationsCompanion copyWith(
      {Value<String>? id,
      Value<String>? sourceType,
      Value<String?>? packageName,
      Value<String?>? appTitle,
      Value<String>? rawText,
      Value<String>? detectedTxType,
      Value<int>? amountMinor,
      Value<String>? currency,
      Value<String>? merchant,
      Value<String?>? matchedAccountId,
      Value<String?>? matchedCategoryId,
      Value<String?>? fromAccountId,
      Value<String>? status,
      Value<String?>? postedTransactionId,
      Value<String?>? dedupKey,
      Value<DateTime>? receivedAt,
      Value<DateTime>? createdAt,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return CapturedNotificationsCompanion(
      id: id ?? this.id,
      sourceType: sourceType ?? this.sourceType,
      packageName: packageName ?? this.packageName,
      appTitle: appTitle ?? this.appTitle,
      rawText: rawText ?? this.rawText,
      detectedTxType: detectedTxType ?? this.detectedTxType,
      amountMinor: amountMinor ?? this.amountMinor,
      currency: currency ?? this.currency,
      merchant: merchant ?? this.merchant,
      matchedAccountId: matchedAccountId ?? this.matchedAccountId,
      matchedCategoryId: matchedCategoryId ?? this.matchedCategoryId,
      fromAccountId: fromAccountId ?? this.fromAccountId,
      status: status ?? this.status,
      postedTransactionId: postedTransactionId ?? this.postedTransactionId,
      dedupKey: dedupKey ?? this.dedupKey,
      receivedAt: receivedAt ?? this.receivedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sourceType.present) {
      map['source_type'] = Variable<String>(sourceType.value);
    }
    if (packageName.present) {
      map['package_name'] = Variable<String>(packageName.value);
    }
    if (appTitle.present) {
      map['app_title'] = Variable<String>(appTitle.value);
    }
    if (rawText.present) {
      map['raw_text'] = Variable<String>(rawText.value);
    }
    if (detectedTxType.present) {
      map['detected_tx_type'] = Variable<String>(detectedTxType.value);
    }
    if (amountMinor.present) {
      map['amount_minor'] = Variable<int>(amountMinor.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (merchant.present) {
      map['merchant'] = Variable<String>(merchant.value);
    }
    if (matchedAccountId.present) {
      map['matched_account_id'] = Variable<String>(matchedAccountId.value);
    }
    if (matchedCategoryId.present) {
      map['matched_category_id'] = Variable<String>(matchedCategoryId.value);
    }
    if (fromAccountId.present) {
      map['from_account_id'] = Variable<String>(fromAccountId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (postedTransactionId.present) {
      map['posted_transaction_id'] =
          Variable<String>(postedTransactionId.value);
    }
    if (dedupKey.present) {
      map['dedup_key'] = Variable<String>(dedupKey.value);
    }
    if (receivedAt.present) {
      map['received_at'] = Variable<int>($CapturedNotificationsTable
          .$converterreceivedAt
          .toSql(receivedAt.value));
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>($CapturedNotificationsTable
          .$convertercreatedAt
          .toSql(createdAt.value));
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>($CapturedNotificationsTable
          .$converterupdatedAt
          .toSql(updatedAt.value));
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CapturedNotificationsCompanion(')
          ..write('id: $id, ')
          ..write('sourceType: $sourceType, ')
          ..write('packageName: $packageName, ')
          ..write('appTitle: $appTitle, ')
          ..write('rawText: $rawText, ')
          ..write('detectedTxType: $detectedTxType, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('currency: $currency, ')
          ..write('merchant: $merchant, ')
          ..write('matchedAccountId: $matchedAccountId, ')
          ..write('matchedCategoryId: $matchedCategoryId, ')
          ..write('fromAccountId: $fromAccountId, ')
          ..write('status: $status, ')
          ..write('postedTransactionId: $postedTransactionId, ')
          ..write('dedupKey: $dedupKey, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $AccountsTable accounts = $AccountsTable(this);
  late final $CategoriesTable categories = $CategoriesTable(this);
  late final $AssetsTable assets = $AssetsTable(this);
  late final $TransactionsTable transactions = $TransactionsTable(this);
  late final $LedgerEntriesTable ledgerEntries = $LedgerEntriesTable(this);
  late final $AssetLotsOrPositionsTable assetLotsOrPositions =
      $AssetLotsOrPositionsTable(this);
  late final $AssetTradeRecordsTable assetTradeRecords =
      $AssetTradeRecordsTable(this);
  late final $FxRatesTable fxRates = $FxRatesTable(this);
  late final $SplitTemplatesTable splitTemplates = $SplitTemplatesTable(this);
  late final $SplitTemplateItemsTable splitTemplateItems =
      $SplitTemplateItemsTable(this);
  late final $AppSettingsTable appSettings = $AppSettingsTable(this);
  late final $RecurringWorkflowsTable recurringWorkflows =
      $RecurringWorkflowsTable(this);
  late final $RecurringWorkflowStepsTable recurringWorkflowSteps =
      $RecurringWorkflowStepsTable(this);
  late final $CaptureAccountRulesTable captureAccountRules =
      $CaptureAccountRulesTable(this);
  late final $CaptureCategoryRulesTable captureCategoryRules =
      $CaptureCategoryRulesTable(this);
  late final $CapturedNotificationsTable capturedNotifications =
      $CapturedNotificationsTable(this);
  late final AccountDao accountDao = AccountDao(this as AppDatabase);
  late final CategoryDao categoryDao = CategoryDao(this as AppDatabase);
  late final InvestmentDao investmentDao = InvestmentDao(this as AppDatabase);
  late final LedgerDao ledgerDao = LedgerDao(this as AppDatabase);
  late final MarketCacheDao marketCacheDao =
      MarketCacheDao(this as AppDatabase);
  late final SegregatedAnalyticsDao segregatedAnalyticsDao =
      SegregatedAnalyticsDao(this as AppDatabase);
  late final RecurringDao recurringDao = RecurringDao(this as AppDatabase);
  late final AutoCaptureDao autoCaptureDao =
      AutoCaptureDao(this as AppDatabase);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
        accounts,
        categories,
        assets,
        transactions,
        ledgerEntries,
        assetLotsOrPositions,
        assetTradeRecords,
        fxRates,
        splitTemplates,
        splitTemplateItems,
        appSettings,
        recurringWorkflows,
        recurringWorkflowSteps,
        captureAccountRules,
        captureCategoryRules,
        capturedNotifications
      ];
}

typedef $$AccountsTableCreateCompanionBuilder = AccountsCompanion Function({
  required String id,
  required String name,
  required String accountType,
  Value<String> subtype,
  required String currency,
  Value<String?> icon,
  Value<String?> colorHex,
  Value<bool> isArchived,
  Value<int> sortOrder,
  required DateTime createdAt,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$AccountsTableUpdateCompanionBuilder = AccountsCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String> accountType,
  Value<String> subtype,
  Value<String> currency,
  Value<String?> icon,
  Value<String?> colorHex,
  Value<bool> isArchived,
  Value<int> sortOrder,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$AccountsTableFilterComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get accountType => $composableBuilder(
      column: $table.accountType, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get subtype => $composableBuilder(
      column: $table.subtype, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get currency => $composableBuilder(
      column: $table.currency, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get icon => $composableBuilder(
      column: $table.icon, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get colorHex => $composableBuilder(
      column: $table.colorHex, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isArchived => $composableBuilder(
      column: $table.isArchived, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get sortOrder => $composableBuilder(
      column: $table.sortOrder, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
          column: $table.createdAt,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
          column: $table.updatedAt,
          builder: (column) => ColumnWithTypeConverterFilters(column));
}

class $$AccountsTableOrderingComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get accountType => $composableBuilder(
      column: $table.accountType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get subtype => $composableBuilder(
      column: $table.subtype, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get currency => $composableBuilder(
      column: $table.currency, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get icon => $composableBuilder(
      column: $table.icon, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get colorHex => $composableBuilder(
      column: $table.colorHex, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isArchived => $composableBuilder(
      column: $table.isArchived, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get sortOrder => $composableBuilder(
      column: $table.sortOrder, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$AccountsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get accountType => $composableBuilder(
      column: $table.accountType, builder: (column) => column);

  GeneratedColumn<String> get subtype =>
      $composableBuilder(column: $table.subtype, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => column);

  GeneratedColumn<String> get colorHex =>
      $composableBuilder(column: $table.colorHex, builder: (column) => column);

  GeneratedColumn<bool> get isArchived => $composableBuilder(
      column: $table.isArchived, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$AccountsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $AccountsTable,
    AccountRow,
    $$AccountsTableFilterComposer,
    $$AccountsTableOrderingComposer,
    $$AccountsTableAnnotationComposer,
    $$AccountsTableCreateCompanionBuilder,
    $$AccountsTableUpdateCompanionBuilder,
    (AccountRow, BaseReferences<_$AppDatabase, $AccountsTable, AccountRow>),
    AccountRow,
    PrefetchHooks Function()> {
  $$AccountsTableTableManager(_$AppDatabase db, $AccountsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AccountsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AccountsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AccountsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String> accountType = const Value.absent(),
            Value<String> subtype = const Value.absent(),
            Value<String> currency = const Value.absent(),
            Value<String?> icon = const Value.absent(),
            Value<String?> colorHex = const Value.absent(),
            Value<bool> isArchived = const Value.absent(),
            Value<int> sortOrder = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              AccountsCompanion(
            id: id,
            name: name,
            accountType: accountType,
            subtype: subtype,
            currency: currency,
            icon: icon,
            colorHex: colorHex,
            isArchived: isArchived,
            sortOrder: sortOrder,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String name,
            required String accountType,
            Value<String> subtype = const Value.absent(),
            required String currency,
            Value<String?> icon = const Value.absent(),
            Value<String?> colorHex = const Value.absent(),
            Value<bool> isArchived = const Value.absent(),
            Value<int> sortOrder = const Value.absent(),
            required DateTime createdAt,
            required DateTime updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              AccountsCompanion.insert(
            id: id,
            name: name,
            accountType: accountType,
            subtype: subtype,
            currency: currency,
            icon: icon,
            colorHex: colorHex,
            isArchived: isArchived,
            sortOrder: sortOrder,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$AccountsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $AccountsTable,
    AccountRow,
    $$AccountsTableFilterComposer,
    $$AccountsTableOrderingComposer,
    $$AccountsTableAnnotationComposer,
    $$AccountsTableCreateCompanionBuilder,
    $$AccountsTableUpdateCompanionBuilder,
    (AccountRow, BaseReferences<_$AppDatabase, $AccountsTable, AccountRow>),
    AccountRow,
    PrefetchHooks Function()>;
typedef $$CategoriesTableCreateCompanionBuilder = CategoriesCompanion Function({
  required String id,
  Value<String?> parentId,
  required String name,
  required String categoryType,
  Value<int> depth,
  Value<String?> icon,
  Value<String?> colorHex,
  Value<bool> isArchived,
  Value<int> sortOrder,
  Value<int?> monthlyBudgetCapMinor,
  Value<String> budgetCapCurrency,
  required DateTime createdAt,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$CategoriesTableUpdateCompanionBuilder = CategoriesCompanion Function({
  Value<String> id,
  Value<String?> parentId,
  Value<String> name,
  Value<String> categoryType,
  Value<int> depth,
  Value<String?> icon,
  Value<String?> colorHex,
  Value<bool> isArchived,
  Value<int> sortOrder,
  Value<int?> monthlyBudgetCapMinor,
  Value<String> budgetCapCurrency,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$CategoriesTableFilterComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get parentId => $composableBuilder(
      column: $table.parentId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get categoryType => $composableBuilder(
      column: $table.categoryType, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get depth => $composableBuilder(
      column: $table.depth, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get icon => $composableBuilder(
      column: $table.icon, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get colorHex => $composableBuilder(
      column: $table.colorHex, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isArchived => $composableBuilder(
      column: $table.isArchived, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get sortOrder => $composableBuilder(
      column: $table.sortOrder, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get monthlyBudgetCapMinor => $composableBuilder(
      column: $table.monthlyBudgetCapMinor,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get budgetCapCurrency => $composableBuilder(
      column: $table.budgetCapCurrency,
      builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
          column: $table.createdAt,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
          column: $table.updatedAt,
          builder: (column) => ColumnWithTypeConverterFilters(column));
}

class $$CategoriesTableOrderingComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get parentId => $composableBuilder(
      column: $table.parentId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get categoryType => $composableBuilder(
      column: $table.categoryType,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get depth => $composableBuilder(
      column: $table.depth, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get icon => $composableBuilder(
      column: $table.icon, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get colorHex => $composableBuilder(
      column: $table.colorHex, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isArchived => $composableBuilder(
      column: $table.isArchived, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get sortOrder => $composableBuilder(
      column: $table.sortOrder, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get monthlyBudgetCapMinor => $composableBuilder(
      column: $table.monthlyBudgetCapMinor,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get budgetCapCurrency => $composableBuilder(
      column: $table.budgetCapCurrency,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$CategoriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get parentId =>
      $composableBuilder(column: $table.parentId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get categoryType => $composableBuilder(
      column: $table.categoryType, builder: (column) => column);

  GeneratedColumn<int> get depth =>
      $composableBuilder(column: $table.depth, builder: (column) => column);

  GeneratedColumn<String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => column);

  GeneratedColumn<String> get colorHex =>
      $composableBuilder(column: $table.colorHex, builder: (column) => column);

  GeneratedColumn<bool> get isArchived => $composableBuilder(
      column: $table.isArchived, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<int> get monthlyBudgetCapMinor => $composableBuilder(
      column: $table.monthlyBudgetCapMinor, builder: (column) => column);

  GeneratedColumn<String> get budgetCapCurrency => $composableBuilder(
      column: $table.budgetCapCurrency, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$CategoriesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $CategoriesTable,
    CategoryRow,
    $$CategoriesTableFilterComposer,
    $$CategoriesTableOrderingComposer,
    $$CategoriesTableAnnotationComposer,
    $$CategoriesTableCreateCompanionBuilder,
    $$CategoriesTableUpdateCompanionBuilder,
    (CategoryRow, BaseReferences<_$AppDatabase, $CategoriesTable, CategoryRow>),
    CategoryRow,
    PrefetchHooks Function()> {
  $$CategoriesTableTableManager(_$AppDatabase db, $CategoriesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CategoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String?> parentId = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String> categoryType = const Value.absent(),
            Value<int> depth = const Value.absent(),
            Value<String?> icon = const Value.absent(),
            Value<String?> colorHex = const Value.absent(),
            Value<bool> isArchived = const Value.absent(),
            Value<int> sortOrder = const Value.absent(),
            Value<int?> monthlyBudgetCapMinor = const Value.absent(),
            Value<String> budgetCapCurrency = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              CategoriesCompanion(
            id: id,
            parentId: parentId,
            name: name,
            categoryType: categoryType,
            depth: depth,
            icon: icon,
            colorHex: colorHex,
            isArchived: isArchived,
            sortOrder: sortOrder,
            monthlyBudgetCapMinor: monthlyBudgetCapMinor,
            budgetCapCurrency: budgetCapCurrency,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            Value<String?> parentId = const Value.absent(),
            required String name,
            required String categoryType,
            Value<int> depth = const Value.absent(),
            Value<String?> icon = const Value.absent(),
            Value<String?> colorHex = const Value.absent(),
            Value<bool> isArchived = const Value.absent(),
            Value<int> sortOrder = const Value.absent(),
            Value<int?> monthlyBudgetCapMinor = const Value.absent(),
            Value<String> budgetCapCurrency = const Value.absent(),
            required DateTime createdAt,
            required DateTime updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              CategoriesCompanion.insert(
            id: id,
            parentId: parentId,
            name: name,
            categoryType: categoryType,
            depth: depth,
            icon: icon,
            colorHex: colorHex,
            isArchived: isArchived,
            sortOrder: sortOrder,
            monthlyBudgetCapMinor: monthlyBudgetCapMinor,
            budgetCapCurrency: budgetCapCurrency,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$CategoriesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $CategoriesTable,
    CategoryRow,
    $$CategoriesTableFilterComposer,
    $$CategoriesTableOrderingComposer,
    $$CategoriesTableAnnotationComposer,
    $$CategoriesTableCreateCompanionBuilder,
    $$CategoriesTableUpdateCompanionBuilder,
    (CategoryRow, BaseReferences<_$AppDatabase, $CategoriesTable, CategoryRow>),
    CategoryRow,
    PrefetchHooks Function()>;
typedef $$AssetsTableCreateCompanionBuilder = AssetsCompanion Function({
  required String id,
  required String ticker,
  required String name,
  required String assetClass,
  required String currency,
  required String priceSource,
  Value<String?> externalId,
  Value<Decimal> lastPrice,
  Value<DateTime?> lastPriceAt,
  Value<bool> isManualOverride,
  Value<String?> unitLabel,
  Value<int?> interestRateBps,
  Value<DateTime?> maturityDate,
  required DateTime createdAt,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$AssetsTableUpdateCompanionBuilder = AssetsCompanion Function({
  Value<String> id,
  Value<String> ticker,
  Value<String> name,
  Value<String> assetClass,
  Value<String> currency,
  Value<String> priceSource,
  Value<String?> externalId,
  Value<Decimal> lastPrice,
  Value<DateTime?> lastPriceAt,
  Value<bool> isManualOverride,
  Value<String?> unitLabel,
  Value<int?> interestRateBps,
  Value<DateTime?> maturityDate,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$AssetsTableFilterComposer
    extends Composer<_$AppDatabase, $AssetsTable> {
  $$AssetsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get ticker => $composableBuilder(
      column: $table.ticker, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get assetClass => $composableBuilder(
      column: $table.assetClass, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get currency => $composableBuilder(
      column: $table.currency, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get priceSource => $composableBuilder(
      column: $table.priceSource, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get externalId => $composableBuilder(
      column: $table.externalId, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Decimal, Decimal, String> get lastPrice =>
      $composableBuilder(
          column: $table.lastPrice,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get lastPriceAt =>
      $composableBuilder(
          column: $table.lastPriceAt,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<bool> get isManualOverride => $composableBuilder(
      column: $table.isManualOverride,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get unitLabel => $composableBuilder(
      column: $table.unitLabel, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get interestRateBps => $composableBuilder(
      column: $table.interestRateBps,
      builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get maturityDate =>
      $composableBuilder(
          column: $table.maturityDate,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
          column: $table.createdAt,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
          column: $table.updatedAt,
          builder: (column) => ColumnWithTypeConverterFilters(column));
}

class $$AssetsTableOrderingComposer
    extends Composer<_$AppDatabase, $AssetsTable> {
  $$AssetsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get ticker => $composableBuilder(
      column: $table.ticker, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get assetClass => $composableBuilder(
      column: $table.assetClass, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get currency => $composableBuilder(
      column: $table.currency, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get priceSource => $composableBuilder(
      column: $table.priceSource, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get externalId => $composableBuilder(
      column: $table.externalId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lastPrice => $composableBuilder(
      column: $table.lastPrice, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get lastPriceAt => $composableBuilder(
      column: $table.lastPriceAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isManualOverride => $composableBuilder(
      column: $table.isManualOverride,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get unitLabel => $composableBuilder(
      column: $table.unitLabel, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get interestRateBps => $composableBuilder(
      column: $table.interestRateBps,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get maturityDate => $composableBuilder(
      column: $table.maturityDate,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$AssetsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AssetsTable> {
  $$AssetsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get ticker =>
      $composableBuilder(column: $table.ticker, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get assetClass => $composableBuilder(
      column: $table.assetClass, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<String> get priceSource => $composableBuilder(
      column: $table.priceSource, builder: (column) => column);

  GeneratedColumn<String> get externalId => $composableBuilder(
      column: $table.externalId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Decimal, String> get lastPrice =>
      $composableBuilder(column: $table.lastPrice, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get lastPriceAt =>
      $composableBuilder(
          column: $table.lastPriceAt, builder: (column) => column);

  GeneratedColumn<bool> get isManualOverride => $composableBuilder(
      column: $table.isManualOverride, builder: (column) => column);

  GeneratedColumn<String> get unitLabel =>
      $composableBuilder(column: $table.unitLabel, builder: (column) => column);

  GeneratedColumn<int> get interestRateBps => $composableBuilder(
      column: $table.interestRateBps, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get maturityDate =>
      $composableBuilder(
          column: $table.maturityDate, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$AssetsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $AssetsTable,
    AssetRow,
    $$AssetsTableFilterComposer,
    $$AssetsTableOrderingComposer,
    $$AssetsTableAnnotationComposer,
    $$AssetsTableCreateCompanionBuilder,
    $$AssetsTableUpdateCompanionBuilder,
    (AssetRow, BaseReferences<_$AppDatabase, $AssetsTable, AssetRow>),
    AssetRow,
    PrefetchHooks Function()> {
  $$AssetsTableTableManager(_$AppDatabase db, $AssetsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AssetsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AssetsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AssetsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> ticker = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String> assetClass = const Value.absent(),
            Value<String> currency = const Value.absent(),
            Value<String> priceSource = const Value.absent(),
            Value<String?> externalId = const Value.absent(),
            Value<Decimal> lastPrice = const Value.absent(),
            Value<DateTime?> lastPriceAt = const Value.absent(),
            Value<bool> isManualOverride = const Value.absent(),
            Value<String?> unitLabel = const Value.absent(),
            Value<int?> interestRateBps = const Value.absent(),
            Value<DateTime?> maturityDate = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              AssetsCompanion(
            id: id,
            ticker: ticker,
            name: name,
            assetClass: assetClass,
            currency: currency,
            priceSource: priceSource,
            externalId: externalId,
            lastPrice: lastPrice,
            lastPriceAt: lastPriceAt,
            isManualOverride: isManualOverride,
            unitLabel: unitLabel,
            interestRateBps: interestRateBps,
            maturityDate: maturityDate,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String ticker,
            required String name,
            required String assetClass,
            required String currency,
            required String priceSource,
            Value<String?> externalId = const Value.absent(),
            Value<Decimal> lastPrice = const Value.absent(),
            Value<DateTime?> lastPriceAt = const Value.absent(),
            Value<bool> isManualOverride = const Value.absent(),
            Value<String?> unitLabel = const Value.absent(),
            Value<int?> interestRateBps = const Value.absent(),
            Value<DateTime?> maturityDate = const Value.absent(),
            required DateTime createdAt,
            required DateTime updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              AssetsCompanion.insert(
            id: id,
            ticker: ticker,
            name: name,
            assetClass: assetClass,
            currency: currency,
            priceSource: priceSource,
            externalId: externalId,
            lastPrice: lastPrice,
            lastPriceAt: lastPriceAt,
            isManualOverride: isManualOverride,
            unitLabel: unitLabel,
            interestRateBps: interestRateBps,
            maturityDate: maturityDate,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$AssetsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $AssetsTable,
    AssetRow,
    $$AssetsTableFilterComposer,
    $$AssetsTableOrderingComposer,
    $$AssetsTableAnnotationComposer,
    $$AssetsTableCreateCompanionBuilder,
    $$AssetsTableUpdateCompanionBuilder,
    (AssetRow, BaseReferences<_$AppDatabase, $AssetsTable, AssetRow>),
    AssetRow,
    PrefetchHooks Function()>;
typedef $$TransactionsTableCreateCompanionBuilder = TransactionsCompanion
    Function({
  required String id,
  required String txType,
  required DateTime occurredAt,
  Value<String> description,
  Value<String?> note,
  required String baseCurrency,
  required String txCurrency,
  required Decimal fxRateToBase,
  Value<String?> externalRef,
  required DateTime createdAt,
  Value<int> rowid,
});
typedef $$TransactionsTableUpdateCompanionBuilder = TransactionsCompanion
    Function({
  Value<String> id,
  Value<String> txType,
  Value<DateTime> occurredAt,
  Value<String> description,
  Value<String?> note,
  Value<String> baseCurrency,
  Value<String> txCurrency,
  Value<Decimal> fxRateToBase,
  Value<String?> externalRef,
  Value<DateTime> createdAt,
  Value<int> rowid,
});

class $$TransactionsTableFilterComposer
    extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get txType => $composableBuilder(
      column: $table.txType, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get occurredAt =>
      $composableBuilder(
          column: $table.occurredAt,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get note => $composableBuilder(
      column: $table.note, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get baseCurrency => $composableBuilder(
      column: $table.baseCurrency, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get txCurrency => $composableBuilder(
      column: $table.txCurrency, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Decimal, Decimal, String> get fxRateToBase =>
      $composableBuilder(
          column: $table.fxRateToBase,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get externalRef => $composableBuilder(
      column: $table.externalRef, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
          column: $table.createdAt,
          builder: (column) => ColumnWithTypeConverterFilters(column));
}

class $$TransactionsTableOrderingComposer
    extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get txType => $composableBuilder(
      column: $table.txType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get occurredAt => $composableBuilder(
      column: $table.occurredAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get note => $composableBuilder(
      column: $table.note, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get baseCurrency => $composableBuilder(
      column: $table.baseCurrency,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get txCurrency => $composableBuilder(
      column: $table.txCurrency, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get fxRateToBase => $composableBuilder(
      column: $table.fxRateToBase,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get externalRef => $composableBuilder(
      column: $table.externalRef, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$TransactionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get txType =>
      $composableBuilder(column: $table.txType, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get occurredAt =>
      $composableBuilder(
          column: $table.occurredAt, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get baseCurrency => $composableBuilder(
      column: $table.baseCurrency, builder: (column) => column);

  GeneratedColumn<String> get txCurrency => $composableBuilder(
      column: $table.txCurrency, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Decimal, String> get fxRateToBase =>
      $composableBuilder(
          column: $table.fxRateToBase, builder: (column) => column);

  GeneratedColumn<String> get externalRef => $composableBuilder(
      column: $table.externalRef, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$TransactionsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $TransactionsTable,
    TransactionRow,
    $$TransactionsTableFilterComposer,
    $$TransactionsTableOrderingComposer,
    $$TransactionsTableAnnotationComposer,
    $$TransactionsTableCreateCompanionBuilder,
    $$TransactionsTableUpdateCompanionBuilder,
    (
      TransactionRow,
      BaseReferences<_$AppDatabase, $TransactionsTable, TransactionRow>
    ),
    TransactionRow,
    PrefetchHooks Function()> {
  $$TransactionsTableTableManager(_$AppDatabase db, $TransactionsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TransactionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TransactionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TransactionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> txType = const Value.absent(),
            Value<DateTime> occurredAt = const Value.absent(),
            Value<String> description = const Value.absent(),
            Value<String?> note = const Value.absent(),
            Value<String> baseCurrency = const Value.absent(),
            Value<String> txCurrency = const Value.absent(),
            Value<Decimal> fxRateToBase = const Value.absent(),
            Value<String?> externalRef = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              TransactionsCompanion(
            id: id,
            txType: txType,
            occurredAt: occurredAt,
            description: description,
            note: note,
            baseCurrency: baseCurrency,
            txCurrency: txCurrency,
            fxRateToBase: fxRateToBase,
            externalRef: externalRef,
            createdAt: createdAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String txType,
            required DateTime occurredAt,
            Value<String> description = const Value.absent(),
            Value<String?> note = const Value.absent(),
            required String baseCurrency,
            required String txCurrency,
            required Decimal fxRateToBase,
            Value<String?> externalRef = const Value.absent(),
            required DateTime createdAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              TransactionsCompanion.insert(
            id: id,
            txType: txType,
            occurredAt: occurredAt,
            description: description,
            note: note,
            baseCurrency: baseCurrency,
            txCurrency: txCurrency,
            fxRateToBase: fxRateToBase,
            externalRef: externalRef,
            createdAt: createdAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$TransactionsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $TransactionsTable,
    TransactionRow,
    $$TransactionsTableFilterComposer,
    $$TransactionsTableOrderingComposer,
    $$TransactionsTableAnnotationComposer,
    $$TransactionsTableCreateCompanionBuilder,
    $$TransactionsTableUpdateCompanionBuilder,
    (
      TransactionRow,
      BaseReferences<_$AppDatabase, $TransactionsTable, TransactionRow>
    ),
    TransactionRow,
    PrefetchHooks Function()>;
typedef $$LedgerEntriesTableCreateCompanionBuilder = LedgerEntriesCompanion
    Function({
  required String id,
  required String transactionId,
  required String accountId,
  Value<String?> categoryId,
  required String entryRole,
  required int amountMinor,
  required String currency,
  required Decimal fxRateToBase,
  Value<String?> memo,
  required DateTime createdAt,
  Value<int> rowid,
});
typedef $$LedgerEntriesTableUpdateCompanionBuilder = LedgerEntriesCompanion
    Function({
  Value<String> id,
  Value<String> transactionId,
  Value<String> accountId,
  Value<String?> categoryId,
  Value<String> entryRole,
  Value<int> amountMinor,
  Value<String> currency,
  Value<Decimal> fxRateToBase,
  Value<String?> memo,
  Value<DateTime> createdAt,
  Value<int> rowid,
});

class $$LedgerEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $LedgerEntriesTable> {
  $$LedgerEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get transactionId => $composableBuilder(
      column: $table.transactionId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get accountId => $composableBuilder(
      column: $table.accountId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get categoryId => $composableBuilder(
      column: $table.categoryId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get entryRole => $composableBuilder(
      column: $table.entryRole, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get amountMinor => $composableBuilder(
      column: $table.amountMinor, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get currency => $composableBuilder(
      column: $table.currency, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Decimal, Decimal, String> get fxRateToBase =>
      $composableBuilder(
          column: $table.fxRateToBase,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get memo => $composableBuilder(
      column: $table.memo, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
          column: $table.createdAt,
          builder: (column) => ColumnWithTypeConverterFilters(column));
}

class $$LedgerEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $LedgerEntriesTable> {
  $$LedgerEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get transactionId => $composableBuilder(
      column: $table.transactionId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get accountId => $composableBuilder(
      column: $table.accountId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get categoryId => $composableBuilder(
      column: $table.categoryId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get entryRole => $composableBuilder(
      column: $table.entryRole, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get amountMinor => $composableBuilder(
      column: $table.amountMinor, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get currency => $composableBuilder(
      column: $table.currency, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get fxRateToBase => $composableBuilder(
      column: $table.fxRateToBase,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get memo => $composableBuilder(
      column: $table.memo, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$LedgerEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $LedgerEntriesTable> {
  $$LedgerEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get transactionId => $composableBuilder(
      column: $table.transactionId, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
      column: $table.categoryId, builder: (column) => column);

  GeneratedColumn<String> get entryRole =>
      $composableBuilder(column: $table.entryRole, builder: (column) => column);

  GeneratedColumn<int> get amountMinor => $composableBuilder(
      column: $table.amountMinor, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Decimal, String> get fxRateToBase =>
      $composableBuilder(
          column: $table.fxRateToBase, builder: (column) => column);

  GeneratedColumn<String> get memo =>
      $composableBuilder(column: $table.memo, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$LedgerEntriesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $LedgerEntriesTable,
    LedgerEntryRow,
    $$LedgerEntriesTableFilterComposer,
    $$LedgerEntriesTableOrderingComposer,
    $$LedgerEntriesTableAnnotationComposer,
    $$LedgerEntriesTableCreateCompanionBuilder,
    $$LedgerEntriesTableUpdateCompanionBuilder,
    (
      LedgerEntryRow,
      BaseReferences<_$AppDatabase, $LedgerEntriesTable, LedgerEntryRow>
    ),
    LedgerEntryRow,
    PrefetchHooks Function()> {
  $$LedgerEntriesTableTableManager(_$AppDatabase db, $LedgerEntriesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LedgerEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LedgerEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LedgerEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> transactionId = const Value.absent(),
            Value<String> accountId = const Value.absent(),
            Value<String?> categoryId = const Value.absent(),
            Value<String> entryRole = const Value.absent(),
            Value<int> amountMinor = const Value.absent(),
            Value<String> currency = const Value.absent(),
            Value<Decimal> fxRateToBase = const Value.absent(),
            Value<String?> memo = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LedgerEntriesCompanion(
            id: id,
            transactionId: transactionId,
            accountId: accountId,
            categoryId: categoryId,
            entryRole: entryRole,
            amountMinor: amountMinor,
            currency: currency,
            fxRateToBase: fxRateToBase,
            memo: memo,
            createdAt: createdAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String transactionId,
            required String accountId,
            Value<String?> categoryId = const Value.absent(),
            required String entryRole,
            required int amountMinor,
            required String currency,
            required Decimal fxRateToBase,
            Value<String?> memo = const Value.absent(),
            required DateTime createdAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              LedgerEntriesCompanion.insert(
            id: id,
            transactionId: transactionId,
            accountId: accountId,
            categoryId: categoryId,
            entryRole: entryRole,
            amountMinor: amountMinor,
            currency: currency,
            fxRateToBase: fxRateToBase,
            memo: memo,
            createdAt: createdAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$LedgerEntriesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $LedgerEntriesTable,
    LedgerEntryRow,
    $$LedgerEntriesTableFilterComposer,
    $$LedgerEntriesTableOrderingComposer,
    $$LedgerEntriesTableAnnotationComposer,
    $$LedgerEntriesTableCreateCompanionBuilder,
    $$LedgerEntriesTableUpdateCompanionBuilder,
    (
      LedgerEntryRow,
      BaseReferences<_$AppDatabase, $LedgerEntriesTable, LedgerEntryRow>
    ),
    LedgerEntryRow,
    PrefetchHooks Function()>;
typedef $$AssetLotsOrPositionsTableCreateCompanionBuilder
    = AssetLotsOrPositionsCompanion Function({
  required String id,
  required String accountId,
  required String categoryId,
  required String assetId,
  Value<Decimal> unitsHeld,
  Value<int> totalCostBasisMinor,
  Value<int> realizedPlMinor,
  Value<int> totalDividendsMinor,
  required String currency,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$AssetLotsOrPositionsTableUpdateCompanionBuilder
    = AssetLotsOrPositionsCompanion Function({
  Value<String> id,
  Value<String> accountId,
  Value<String> categoryId,
  Value<String> assetId,
  Value<Decimal> unitsHeld,
  Value<int> totalCostBasisMinor,
  Value<int> realizedPlMinor,
  Value<int> totalDividendsMinor,
  Value<String> currency,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$AssetLotsOrPositionsTableFilterComposer
    extends Composer<_$AppDatabase, $AssetLotsOrPositionsTable> {
  $$AssetLotsOrPositionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get accountId => $composableBuilder(
      column: $table.accountId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get categoryId => $composableBuilder(
      column: $table.categoryId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get assetId => $composableBuilder(
      column: $table.assetId, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Decimal, Decimal, String> get unitsHeld =>
      $composableBuilder(
          column: $table.unitsHeld,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<int> get totalCostBasisMinor => $composableBuilder(
      column: $table.totalCostBasisMinor,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get realizedPlMinor => $composableBuilder(
      column: $table.realizedPlMinor,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get totalDividendsMinor => $composableBuilder(
      column: $table.totalDividendsMinor,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get currency => $composableBuilder(
      column: $table.currency, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
          column: $table.updatedAt,
          builder: (column) => ColumnWithTypeConverterFilters(column));
}

class $$AssetLotsOrPositionsTableOrderingComposer
    extends Composer<_$AppDatabase, $AssetLotsOrPositionsTable> {
  $$AssetLotsOrPositionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get accountId => $composableBuilder(
      column: $table.accountId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get categoryId => $composableBuilder(
      column: $table.categoryId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get assetId => $composableBuilder(
      column: $table.assetId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get unitsHeld => $composableBuilder(
      column: $table.unitsHeld, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get totalCostBasisMinor => $composableBuilder(
      column: $table.totalCostBasisMinor,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get realizedPlMinor => $composableBuilder(
      column: $table.realizedPlMinor,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get totalDividendsMinor => $composableBuilder(
      column: $table.totalDividendsMinor,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get currency => $composableBuilder(
      column: $table.currency, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$AssetLotsOrPositionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AssetLotsOrPositionsTable> {
  $$AssetLotsOrPositionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
      column: $table.categoryId, builder: (column) => column);

  GeneratedColumn<String> get assetId =>
      $composableBuilder(column: $table.assetId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Decimal, String> get unitsHeld =>
      $composableBuilder(column: $table.unitsHeld, builder: (column) => column);

  GeneratedColumn<int> get totalCostBasisMinor => $composableBuilder(
      column: $table.totalCostBasisMinor, builder: (column) => column);

  GeneratedColumn<int> get realizedPlMinor => $composableBuilder(
      column: $table.realizedPlMinor, builder: (column) => column);

  GeneratedColumn<int> get totalDividendsMinor => $composableBuilder(
      column: $table.totalDividendsMinor, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$AssetLotsOrPositionsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $AssetLotsOrPositionsTable,
    AssetPositionRow,
    $$AssetLotsOrPositionsTableFilterComposer,
    $$AssetLotsOrPositionsTableOrderingComposer,
    $$AssetLotsOrPositionsTableAnnotationComposer,
    $$AssetLotsOrPositionsTableCreateCompanionBuilder,
    $$AssetLotsOrPositionsTableUpdateCompanionBuilder,
    (
      AssetPositionRow,
      BaseReferences<_$AppDatabase, $AssetLotsOrPositionsTable,
          AssetPositionRow>
    ),
    AssetPositionRow,
    PrefetchHooks Function()> {
  $$AssetLotsOrPositionsTableTableManager(
      _$AppDatabase db, $AssetLotsOrPositionsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AssetLotsOrPositionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AssetLotsOrPositionsTableOrderingComposer(
                  $db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AssetLotsOrPositionsTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> accountId = const Value.absent(),
            Value<String> categoryId = const Value.absent(),
            Value<String> assetId = const Value.absent(),
            Value<Decimal> unitsHeld = const Value.absent(),
            Value<int> totalCostBasisMinor = const Value.absent(),
            Value<int> realizedPlMinor = const Value.absent(),
            Value<int> totalDividendsMinor = const Value.absent(),
            Value<String> currency = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              AssetLotsOrPositionsCompanion(
            id: id,
            accountId: accountId,
            categoryId: categoryId,
            assetId: assetId,
            unitsHeld: unitsHeld,
            totalCostBasisMinor: totalCostBasisMinor,
            realizedPlMinor: realizedPlMinor,
            totalDividendsMinor: totalDividendsMinor,
            currency: currency,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String accountId,
            required String categoryId,
            required String assetId,
            Value<Decimal> unitsHeld = const Value.absent(),
            Value<int> totalCostBasisMinor = const Value.absent(),
            Value<int> realizedPlMinor = const Value.absent(),
            Value<int> totalDividendsMinor = const Value.absent(),
            required String currency,
            required DateTime updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              AssetLotsOrPositionsCompanion.insert(
            id: id,
            accountId: accountId,
            categoryId: categoryId,
            assetId: assetId,
            unitsHeld: unitsHeld,
            totalCostBasisMinor: totalCostBasisMinor,
            realizedPlMinor: realizedPlMinor,
            totalDividendsMinor: totalDividendsMinor,
            currency: currency,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$AssetLotsOrPositionsTableProcessedTableManager
    = ProcessedTableManager<
        _$AppDatabase,
        $AssetLotsOrPositionsTable,
        AssetPositionRow,
        $$AssetLotsOrPositionsTableFilterComposer,
        $$AssetLotsOrPositionsTableOrderingComposer,
        $$AssetLotsOrPositionsTableAnnotationComposer,
        $$AssetLotsOrPositionsTableCreateCompanionBuilder,
        $$AssetLotsOrPositionsTableUpdateCompanionBuilder,
        (
          AssetPositionRow,
          BaseReferences<_$AppDatabase, $AssetLotsOrPositionsTable,
              AssetPositionRow>
        ),
        AssetPositionRow,
        PrefetchHooks Function()>;
typedef $$AssetTradeRecordsTableCreateCompanionBuilder
    = AssetTradeRecordsCompanion Function({
  required String id,
  required String transactionId,
  required String positionId,
  required String accountId,
  required String categoryId,
  required String assetId,
  required String tradeType,
  required Decimal units,
  required Decimal unitPrice,
  required int grossAmountMinor,
  Value<int> feeMinor,
  required int netCashImpactMinor,
  required int costBasisDeltaMinor,
  Value<int> realizedPlMinor,
  required DateTime executedAt,
  Value<int> rowid,
});
typedef $$AssetTradeRecordsTableUpdateCompanionBuilder
    = AssetTradeRecordsCompanion Function({
  Value<String> id,
  Value<String> transactionId,
  Value<String> positionId,
  Value<String> accountId,
  Value<String> categoryId,
  Value<String> assetId,
  Value<String> tradeType,
  Value<Decimal> units,
  Value<Decimal> unitPrice,
  Value<int> grossAmountMinor,
  Value<int> feeMinor,
  Value<int> netCashImpactMinor,
  Value<int> costBasisDeltaMinor,
  Value<int> realizedPlMinor,
  Value<DateTime> executedAt,
  Value<int> rowid,
});

class $$AssetTradeRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $AssetTradeRecordsTable> {
  $$AssetTradeRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get transactionId => $composableBuilder(
      column: $table.transactionId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get positionId => $composableBuilder(
      column: $table.positionId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get accountId => $composableBuilder(
      column: $table.accountId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get categoryId => $composableBuilder(
      column: $table.categoryId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get assetId => $composableBuilder(
      column: $table.assetId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get tradeType => $composableBuilder(
      column: $table.tradeType, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Decimal, Decimal, String> get units =>
      $composableBuilder(
          column: $table.units,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Decimal, Decimal, String> get unitPrice =>
      $composableBuilder(
          column: $table.unitPrice,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<int> get grossAmountMinor => $composableBuilder(
      column: $table.grossAmountMinor,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get feeMinor => $composableBuilder(
      column: $table.feeMinor, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get netCashImpactMinor => $composableBuilder(
      column: $table.netCashImpactMinor,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get costBasisDeltaMinor => $composableBuilder(
      column: $table.costBasisDeltaMinor,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get realizedPlMinor => $composableBuilder(
      column: $table.realizedPlMinor,
      builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get executedAt =>
      $composableBuilder(
          column: $table.executedAt,
          builder: (column) => ColumnWithTypeConverterFilters(column));
}

class $$AssetTradeRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $AssetTradeRecordsTable> {
  $$AssetTradeRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get transactionId => $composableBuilder(
      column: $table.transactionId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get positionId => $composableBuilder(
      column: $table.positionId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get accountId => $composableBuilder(
      column: $table.accountId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get categoryId => $composableBuilder(
      column: $table.categoryId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get assetId => $composableBuilder(
      column: $table.assetId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get tradeType => $composableBuilder(
      column: $table.tradeType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get units => $composableBuilder(
      column: $table.units, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get unitPrice => $composableBuilder(
      column: $table.unitPrice, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get grossAmountMinor => $composableBuilder(
      column: $table.grossAmountMinor,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get feeMinor => $composableBuilder(
      column: $table.feeMinor, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get netCashImpactMinor => $composableBuilder(
      column: $table.netCashImpactMinor,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get costBasisDeltaMinor => $composableBuilder(
      column: $table.costBasisDeltaMinor,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get realizedPlMinor => $composableBuilder(
      column: $table.realizedPlMinor,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get executedAt => $composableBuilder(
      column: $table.executedAt, builder: (column) => ColumnOrderings(column));
}

class $$AssetTradeRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AssetTradeRecordsTable> {
  $$AssetTradeRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get transactionId => $composableBuilder(
      column: $table.transactionId, builder: (column) => column);

  GeneratedColumn<String> get positionId => $composableBuilder(
      column: $table.positionId, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
      column: $table.categoryId, builder: (column) => column);

  GeneratedColumn<String> get assetId =>
      $composableBuilder(column: $table.assetId, builder: (column) => column);

  GeneratedColumn<String> get tradeType =>
      $composableBuilder(column: $table.tradeType, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Decimal, String> get units =>
      $composableBuilder(column: $table.units, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Decimal, String> get unitPrice =>
      $composableBuilder(column: $table.unitPrice, builder: (column) => column);

  GeneratedColumn<int> get grossAmountMinor => $composableBuilder(
      column: $table.grossAmountMinor, builder: (column) => column);

  GeneratedColumn<int> get feeMinor =>
      $composableBuilder(column: $table.feeMinor, builder: (column) => column);

  GeneratedColumn<int> get netCashImpactMinor => $composableBuilder(
      column: $table.netCashImpactMinor, builder: (column) => column);

  GeneratedColumn<int> get costBasisDeltaMinor => $composableBuilder(
      column: $table.costBasisDeltaMinor, builder: (column) => column);

  GeneratedColumn<int> get realizedPlMinor => $composableBuilder(
      column: $table.realizedPlMinor, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get executedAt =>
      $composableBuilder(
          column: $table.executedAt, builder: (column) => column);
}

class $$AssetTradeRecordsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $AssetTradeRecordsTable,
    AssetTradeRecordRow,
    $$AssetTradeRecordsTableFilterComposer,
    $$AssetTradeRecordsTableOrderingComposer,
    $$AssetTradeRecordsTableAnnotationComposer,
    $$AssetTradeRecordsTableCreateCompanionBuilder,
    $$AssetTradeRecordsTableUpdateCompanionBuilder,
    (
      AssetTradeRecordRow,
      BaseReferences<_$AppDatabase, $AssetTradeRecordsTable,
          AssetTradeRecordRow>
    ),
    AssetTradeRecordRow,
    PrefetchHooks Function()> {
  $$AssetTradeRecordsTableTableManager(
      _$AppDatabase db, $AssetTradeRecordsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AssetTradeRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AssetTradeRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AssetTradeRecordsTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> transactionId = const Value.absent(),
            Value<String> positionId = const Value.absent(),
            Value<String> accountId = const Value.absent(),
            Value<String> categoryId = const Value.absent(),
            Value<String> assetId = const Value.absent(),
            Value<String> tradeType = const Value.absent(),
            Value<Decimal> units = const Value.absent(),
            Value<Decimal> unitPrice = const Value.absent(),
            Value<int> grossAmountMinor = const Value.absent(),
            Value<int> feeMinor = const Value.absent(),
            Value<int> netCashImpactMinor = const Value.absent(),
            Value<int> costBasisDeltaMinor = const Value.absent(),
            Value<int> realizedPlMinor = const Value.absent(),
            Value<DateTime> executedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              AssetTradeRecordsCompanion(
            id: id,
            transactionId: transactionId,
            positionId: positionId,
            accountId: accountId,
            categoryId: categoryId,
            assetId: assetId,
            tradeType: tradeType,
            units: units,
            unitPrice: unitPrice,
            grossAmountMinor: grossAmountMinor,
            feeMinor: feeMinor,
            netCashImpactMinor: netCashImpactMinor,
            costBasisDeltaMinor: costBasisDeltaMinor,
            realizedPlMinor: realizedPlMinor,
            executedAt: executedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String transactionId,
            required String positionId,
            required String accountId,
            required String categoryId,
            required String assetId,
            required String tradeType,
            required Decimal units,
            required Decimal unitPrice,
            required int grossAmountMinor,
            Value<int> feeMinor = const Value.absent(),
            required int netCashImpactMinor,
            required int costBasisDeltaMinor,
            Value<int> realizedPlMinor = const Value.absent(),
            required DateTime executedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              AssetTradeRecordsCompanion.insert(
            id: id,
            transactionId: transactionId,
            positionId: positionId,
            accountId: accountId,
            categoryId: categoryId,
            assetId: assetId,
            tradeType: tradeType,
            units: units,
            unitPrice: unitPrice,
            grossAmountMinor: grossAmountMinor,
            feeMinor: feeMinor,
            netCashImpactMinor: netCashImpactMinor,
            costBasisDeltaMinor: costBasisDeltaMinor,
            realizedPlMinor: realizedPlMinor,
            executedAt: executedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$AssetTradeRecordsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $AssetTradeRecordsTable,
    AssetTradeRecordRow,
    $$AssetTradeRecordsTableFilterComposer,
    $$AssetTradeRecordsTableOrderingComposer,
    $$AssetTradeRecordsTableAnnotationComposer,
    $$AssetTradeRecordsTableCreateCompanionBuilder,
    $$AssetTradeRecordsTableUpdateCompanionBuilder,
    (
      AssetTradeRecordRow,
      BaseReferences<_$AppDatabase, $AssetTradeRecordsTable,
          AssetTradeRecordRow>
    ),
    AssetTradeRecordRow,
    PrefetchHooks Function()>;
typedef $$FxRatesTableCreateCompanionBuilder = FxRatesCompanion Function({
  required String baseCurrency,
  required String quoteCurrency,
  required Decimal rate,
  required String source,
  required DateTime fetchedAt,
  Value<int> rowid,
});
typedef $$FxRatesTableUpdateCompanionBuilder = FxRatesCompanion Function({
  Value<String> baseCurrency,
  Value<String> quoteCurrency,
  Value<Decimal> rate,
  Value<String> source,
  Value<DateTime> fetchedAt,
  Value<int> rowid,
});

class $$FxRatesTableFilterComposer
    extends Composer<_$AppDatabase, $FxRatesTable> {
  $$FxRatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get baseCurrency => $composableBuilder(
      column: $table.baseCurrency, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get quoteCurrency => $composableBuilder(
      column: $table.quoteCurrency, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Decimal, Decimal, String> get rate =>
      $composableBuilder(
          column: $table.rate,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get source => $composableBuilder(
      column: $table.source, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get fetchedAt =>
      $composableBuilder(
          column: $table.fetchedAt,
          builder: (column) => ColumnWithTypeConverterFilters(column));
}

class $$FxRatesTableOrderingComposer
    extends Composer<_$AppDatabase, $FxRatesTable> {
  $$FxRatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get baseCurrency => $composableBuilder(
      column: $table.baseCurrency,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get quoteCurrency => $composableBuilder(
      column: $table.quoteCurrency,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get rate => $composableBuilder(
      column: $table.rate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get source => $composableBuilder(
      column: $table.source, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get fetchedAt => $composableBuilder(
      column: $table.fetchedAt, builder: (column) => ColumnOrderings(column));
}

class $$FxRatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $FxRatesTable> {
  $$FxRatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get baseCurrency => $composableBuilder(
      column: $table.baseCurrency, builder: (column) => column);

  GeneratedColumn<String> get quoteCurrency => $composableBuilder(
      column: $table.quoteCurrency, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Decimal, String> get rate =>
      $composableBuilder(column: $table.rate, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => column);
}

class $$FxRatesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $FxRatesTable,
    FxRateRow,
    $$FxRatesTableFilterComposer,
    $$FxRatesTableOrderingComposer,
    $$FxRatesTableAnnotationComposer,
    $$FxRatesTableCreateCompanionBuilder,
    $$FxRatesTableUpdateCompanionBuilder,
    (FxRateRow, BaseReferences<_$AppDatabase, $FxRatesTable, FxRateRow>),
    FxRateRow,
    PrefetchHooks Function()> {
  $$FxRatesTableTableManager(_$AppDatabase db, $FxRatesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FxRatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FxRatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FxRatesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> baseCurrency = const Value.absent(),
            Value<String> quoteCurrency = const Value.absent(),
            Value<Decimal> rate = const Value.absent(),
            Value<String> source = const Value.absent(),
            Value<DateTime> fetchedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              FxRatesCompanion(
            baseCurrency: baseCurrency,
            quoteCurrency: quoteCurrency,
            rate: rate,
            source: source,
            fetchedAt: fetchedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String baseCurrency,
            required String quoteCurrency,
            required Decimal rate,
            required String source,
            required DateTime fetchedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              FxRatesCompanion.insert(
            baseCurrency: baseCurrency,
            quoteCurrency: quoteCurrency,
            rate: rate,
            source: source,
            fetchedAt: fetchedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$FxRatesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $FxRatesTable,
    FxRateRow,
    $$FxRatesTableFilterComposer,
    $$FxRatesTableOrderingComposer,
    $$FxRatesTableAnnotationComposer,
    $$FxRatesTableCreateCompanionBuilder,
    $$FxRatesTableUpdateCompanionBuilder,
    (FxRateRow, BaseReferences<_$AppDatabase, $FxRatesTable, FxRateRow>),
    FxRateRow,
    PrefetchHooks Function()>;
typedef $$SplitTemplatesTableCreateCompanionBuilder = SplitTemplatesCompanion
    Function({
  required String id,
  required String name,
  Value<String?> defaultAccountId,
  Value<bool> isActive,
  required DateTime createdAt,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$SplitTemplatesTableUpdateCompanionBuilder = SplitTemplatesCompanion
    Function({
  Value<String> id,
  Value<String> name,
  Value<String?> defaultAccountId,
  Value<bool> isActive,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$SplitTemplatesTableFilterComposer
    extends Composer<_$AppDatabase, $SplitTemplatesTable> {
  $$SplitTemplatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get defaultAccountId => $composableBuilder(
      column: $table.defaultAccountId,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isActive => $composableBuilder(
      column: $table.isActive, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
          column: $table.createdAt,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
          column: $table.updatedAt,
          builder: (column) => ColumnWithTypeConverterFilters(column));
}

class $$SplitTemplatesTableOrderingComposer
    extends Composer<_$AppDatabase, $SplitTemplatesTable> {
  $$SplitTemplatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get defaultAccountId => $composableBuilder(
      column: $table.defaultAccountId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isActive => $composableBuilder(
      column: $table.isActive, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$SplitTemplatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SplitTemplatesTable> {
  $$SplitTemplatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get defaultAccountId => $composableBuilder(
      column: $table.defaultAccountId, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$SplitTemplatesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $SplitTemplatesTable,
    SplitTemplateRow,
    $$SplitTemplatesTableFilterComposer,
    $$SplitTemplatesTableOrderingComposer,
    $$SplitTemplatesTableAnnotationComposer,
    $$SplitTemplatesTableCreateCompanionBuilder,
    $$SplitTemplatesTableUpdateCompanionBuilder,
    (
      SplitTemplateRow,
      BaseReferences<_$AppDatabase, $SplitTemplatesTable, SplitTemplateRow>
    ),
    SplitTemplateRow,
    PrefetchHooks Function()> {
  $$SplitTemplatesTableTableManager(
      _$AppDatabase db, $SplitTemplatesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SplitTemplatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SplitTemplatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SplitTemplatesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String?> defaultAccountId = const Value.absent(),
            Value<bool> isActive = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SplitTemplatesCompanion(
            id: id,
            name: name,
            defaultAccountId: defaultAccountId,
            isActive: isActive,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String name,
            Value<String?> defaultAccountId = const Value.absent(),
            Value<bool> isActive = const Value.absent(),
            required DateTime createdAt,
            required DateTime updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              SplitTemplatesCompanion.insert(
            id: id,
            name: name,
            defaultAccountId: defaultAccountId,
            isActive: isActive,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$SplitTemplatesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $SplitTemplatesTable,
    SplitTemplateRow,
    $$SplitTemplatesTableFilterComposer,
    $$SplitTemplatesTableOrderingComposer,
    $$SplitTemplatesTableAnnotationComposer,
    $$SplitTemplatesTableCreateCompanionBuilder,
    $$SplitTemplatesTableUpdateCompanionBuilder,
    (
      SplitTemplateRow,
      BaseReferences<_$AppDatabase, $SplitTemplatesTable, SplitTemplateRow>
    ),
    SplitTemplateRow,
    PrefetchHooks Function()>;
typedef $$SplitTemplateItemsTableCreateCompanionBuilder
    = SplitTemplateItemsCompanion Function({
  required String id,
  required String templateId,
  required String categoryId,
  required int allocationBps,
  Value<int> sortOrder,
  Value<int> rowid,
});
typedef $$SplitTemplateItemsTableUpdateCompanionBuilder
    = SplitTemplateItemsCompanion Function({
  Value<String> id,
  Value<String> templateId,
  Value<String> categoryId,
  Value<int> allocationBps,
  Value<int> sortOrder,
  Value<int> rowid,
});

class $$SplitTemplateItemsTableFilterComposer
    extends Composer<_$AppDatabase, $SplitTemplateItemsTable> {
  $$SplitTemplateItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get templateId => $composableBuilder(
      column: $table.templateId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get categoryId => $composableBuilder(
      column: $table.categoryId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get allocationBps => $composableBuilder(
      column: $table.allocationBps, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get sortOrder => $composableBuilder(
      column: $table.sortOrder, builder: (column) => ColumnFilters(column));
}

class $$SplitTemplateItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $SplitTemplateItemsTable> {
  $$SplitTemplateItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get templateId => $composableBuilder(
      column: $table.templateId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get categoryId => $composableBuilder(
      column: $table.categoryId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get allocationBps => $composableBuilder(
      column: $table.allocationBps,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get sortOrder => $composableBuilder(
      column: $table.sortOrder, builder: (column) => ColumnOrderings(column));
}

class $$SplitTemplateItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SplitTemplateItemsTable> {
  $$SplitTemplateItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get templateId => $composableBuilder(
      column: $table.templateId, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
      column: $table.categoryId, builder: (column) => column);

  GeneratedColumn<int> get allocationBps => $composableBuilder(
      column: $table.allocationBps, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);
}

class $$SplitTemplateItemsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $SplitTemplateItemsTable,
    SplitTemplateItemRow,
    $$SplitTemplateItemsTableFilterComposer,
    $$SplitTemplateItemsTableOrderingComposer,
    $$SplitTemplateItemsTableAnnotationComposer,
    $$SplitTemplateItemsTableCreateCompanionBuilder,
    $$SplitTemplateItemsTableUpdateCompanionBuilder,
    (
      SplitTemplateItemRow,
      BaseReferences<_$AppDatabase, $SplitTemplateItemsTable,
          SplitTemplateItemRow>
    ),
    SplitTemplateItemRow,
    PrefetchHooks Function()> {
  $$SplitTemplateItemsTableTableManager(
      _$AppDatabase db, $SplitTemplateItemsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SplitTemplateItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SplitTemplateItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SplitTemplateItemsTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> templateId = const Value.absent(),
            Value<String> categoryId = const Value.absent(),
            Value<int> allocationBps = const Value.absent(),
            Value<int> sortOrder = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SplitTemplateItemsCompanion(
            id: id,
            templateId: templateId,
            categoryId: categoryId,
            allocationBps: allocationBps,
            sortOrder: sortOrder,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String templateId,
            required String categoryId,
            required int allocationBps,
            Value<int> sortOrder = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SplitTemplateItemsCompanion.insert(
            id: id,
            templateId: templateId,
            categoryId: categoryId,
            allocationBps: allocationBps,
            sortOrder: sortOrder,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$SplitTemplateItemsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $SplitTemplateItemsTable,
    SplitTemplateItemRow,
    $$SplitTemplateItemsTableFilterComposer,
    $$SplitTemplateItemsTableOrderingComposer,
    $$SplitTemplateItemsTableAnnotationComposer,
    $$SplitTemplateItemsTableCreateCompanionBuilder,
    $$SplitTemplateItemsTableUpdateCompanionBuilder,
    (
      SplitTemplateItemRow,
      BaseReferences<_$AppDatabase, $SplitTemplateItemsTable,
          SplitTemplateItemRow>
    ),
    SplitTemplateItemRow,
    PrefetchHooks Function()>;
typedef $$AppSettingsTableCreateCompanionBuilder = AppSettingsCompanion
    Function({
  required String key,
  required String value,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$AppSettingsTableUpdateCompanionBuilder = AppSettingsCompanion
    Function({
  Value<String> key,
  Value<String> value,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$AppSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get value => $composableBuilder(
      column: $table.value, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
          column: $table.updatedAt,
          builder: (column) => ColumnWithTypeConverterFilters(column));
}

class $$AppSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get value => $composableBuilder(
      column: $table.value, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$AppSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$AppSettingsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $AppSettingsTable,
    AppSettingRow,
    $$AppSettingsTableFilterComposer,
    $$AppSettingsTableOrderingComposer,
    $$AppSettingsTableAnnotationComposer,
    $$AppSettingsTableCreateCompanionBuilder,
    $$AppSettingsTableUpdateCompanionBuilder,
    (
      AppSettingRow,
      BaseReferences<_$AppDatabase, $AppSettingsTable, AppSettingRow>
    ),
    AppSettingRow,
    PrefetchHooks Function()> {
  $$AppSettingsTableTableManager(_$AppDatabase db, $AppSettingsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              AppSettingsCompanion(
            key: key,
            value: value,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String key,
            required String value,
            required DateTime updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              AppSettingsCompanion.insert(
            key: key,
            value: value,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$AppSettingsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $AppSettingsTable,
    AppSettingRow,
    $$AppSettingsTableFilterComposer,
    $$AppSettingsTableOrderingComposer,
    $$AppSettingsTableAnnotationComposer,
    $$AppSettingsTableCreateCompanionBuilder,
    $$AppSettingsTableUpdateCompanionBuilder,
    (
      AppSettingRow,
      BaseReferences<_$AppDatabase, $AppSettingsTable, AppSettingRow>
    ),
    AppSettingRow,
    PrefetchHooks Function()>;
typedef $$RecurringWorkflowsTableCreateCompanionBuilder
    = RecurringWorkflowsCompanion Function({
  required String id,
  required String title,
  Value<bool> isActive,
  required String frequency,
  Value<int> intervalCount,
  Value<String> weekdaysCsv,
  Value<int?> dayOfMonth,
  Value<int?> monthOfYear,
  required DateTime startDate,
  Value<DateTime?> endDate,
  Value<int?> maxOccurrences,
  Value<int> occurrencesCompleted,
  required String executionBehavior,
  Value<DateTime?> nextRunAt,
  Value<DateTime?> lastRunAt,
  Value<String?> lastError,
  required DateTime createdAt,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$RecurringWorkflowsTableUpdateCompanionBuilder
    = RecurringWorkflowsCompanion Function({
  Value<String> id,
  Value<String> title,
  Value<bool> isActive,
  Value<String> frequency,
  Value<int> intervalCount,
  Value<String> weekdaysCsv,
  Value<int?> dayOfMonth,
  Value<int?> monthOfYear,
  Value<DateTime> startDate,
  Value<DateTime?> endDate,
  Value<int?> maxOccurrences,
  Value<int> occurrencesCompleted,
  Value<String> executionBehavior,
  Value<DateTime?> nextRunAt,
  Value<DateTime?> lastRunAt,
  Value<String?> lastError,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$RecurringWorkflowsTableFilterComposer
    extends Composer<_$AppDatabase, $RecurringWorkflowsTable> {
  $$RecurringWorkflowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isActive => $composableBuilder(
      column: $table.isActive, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get frequency => $composableBuilder(
      column: $table.frequency, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get intervalCount => $composableBuilder(
      column: $table.intervalCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get weekdaysCsv => $composableBuilder(
      column: $table.weekdaysCsv, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get dayOfMonth => $composableBuilder(
      column: $table.dayOfMonth, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get monthOfYear => $composableBuilder(
      column: $table.monthOfYear, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get startDate =>
      $composableBuilder(
          column: $table.startDate,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get endDate =>
      $composableBuilder(
          column: $table.endDate,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<int> get maxOccurrences => $composableBuilder(
      column: $table.maxOccurrences,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get occurrencesCompleted => $composableBuilder(
      column: $table.occurrencesCompleted,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get executionBehavior => $composableBuilder(
      column: $table.executionBehavior,
      builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get nextRunAt =>
      $composableBuilder(
          column: $table.nextRunAt,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get lastRunAt =>
      $composableBuilder(
          column: $table.lastRunAt,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get lastError => $composableBuilder(
      column: $table.lastError, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
          column: $table.createdAt,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
          column: $table.updatedAt,
          builder: (column) => ColumnWithTypeConverterFilters(column));
}

class $$RecurringWorkflowsTableOrderingComposer
    extends Composer<_$AppDatabase, $RecurringWorkflowsTable> {
  $$RecurringWorkflowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isActive => $composableBuilder(
      column: $table.isActive, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get frequency => $composableBuilder(
      column: $table.frequency, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get intervalCount => $composableBuilder(
      column: $table.intervalCount,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get weekdaysCsv => $composableBuilder(
      column: $table.weekdaysCsv, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get dayOfMonth => $composableBuilder(
      column: $table.dayOfMonth, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get monthOfYear => $composableBuilder(
      column: $table.monthOfYear, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get startDate => $composableBuilder(
      column: $table.startDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get endDate => $composableBuilder(
      column: $table.endDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get maxOccurrences => $composableBuilder(
      column: $table.maxOccurrences,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get occurrencesCompleted => $composableBuilder(
      column: $table.occurrencesCompleted,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get executionBehavior => $composableBuilder(
      column: $table.executionBehavior,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get nextRunAt => $composableBuilder(
      column: $table.nextRunAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get lastRunAt => $composableBuilder(
      column: $table.lastRunAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lastError => $composableBuilder(
      column: $table.lastError, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$RecurringWorkflowsTableAnnotationComposer
    extends Composer<_$AppDatabase, $RecurringWorkflowsTable> {
  $$RecurringWorkflowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<String> get frequency =>
      $composableBuilder(column: $table.frequency, builder: (column) => column);

  GeneratedColumn<int> get intervalCount => $composableBuilder(
      column: $table.intervalCount, builder: (column) => column);

  GeneratedColumn<String> get weekdaysCsv => $composableBuilder(
      column: $table.weekdaysCsv, builder: (column) => column);

  GeneratedColumn<int> get dayOfMonth => $composableBuilder(
      column: $table.dayOfMonth, builder: (column) => column);

  GeneratedColumn<int> get monthOfYear => $composableBuilder(
      column: $table.monthOfYear, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get startDate =>
      $composableBuilder(column: $table.startDate, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get endDate =>
      $composableBuilder(column: $table.endDate, builder: (column) => column);

  GeneratedColumn<int> get maxOccurrences => $composableBuilder(
      column: $table.maxOccurrences, builder: (column) => column);

  GeneratedColumn<int> get occurrencesCompleted => $composableBuilder(
      column: $table.occurrencesCompleted, builder: (column) => column);

  GeneratedColumn<String> get executionBehavior => $composableBuilder(
      column: $table.executionBehavior, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get nextRunAt =>
      $composableBuilder(column: $table.nextRunAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get lastRunAt =>
      $composableBuilder(column: $table.lastRunAt, builder: (column) => column);

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$RecurringWorkflowsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $RecurringWorkflowsTable,
    RecurringWorkflowRow,
    $$RecurringWorkflowsTableFilterComposer,
    $$RecurringWorkflowsTableOrderingComposer,
    $$RecurringWorkflowsTableAnnotationComposer,
    $$RecurringWorkflowsTableCreateCompanionBuilder,
    $$RecurringWorkflowsTableUpdateCompanionBuilder,
    (
      RecurringWorkflowRow,
      BaseReferences<_$AppDatabase, $RecurringWorkflowsTable,
          RecurringWorkflowRow>
    ),
    RecurringWorkflowRow,
    PrefetchHooks Function()> {
  $$RecurringWorkflowsTableTableManager(
      _$AppDatabase db, $RecurringWorkflowsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RecurringWorkflowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RecurringWorkflowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RecurringWorkflowsTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> title = const Value.absent(),
            Value<bool> isActive = const Value.absent(),
            Value<String> frequency = const Value.absent(),
            Value<int> intervalCount = const Value.absent(),
            Value<String> weekdaysCsv = const Value.absent(),
            Value<int?> dayOfMonth = const Value.absent(),
            Value<int?> monthOfYear = const Value.absent(),
            Value<DateTime> startDate = const Value.absent(),
            Value<DateTime?> endDate = const Value.absent(),
            Value<int?> maxOccurrences = const Value.absent(),
            Value<int> occurrencesCompleted = const Value.absent(),
            Value<String> executionBehavior = const Value.absent(),
            Value<DateTime?> nextRunAt = const Value.absent(),
            Value<DateTime?> lastRunAt = const Value.absent(),
            Value<String?> lastError = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              RecurringWorkflowsCompanion(
            id: id,
            title: title,
            isActive: isActive,
            frequency: frequency,
            intervalCount: intervalCount,
            weekdaysCsv: weekdaysCsv,
            dayOfMonth: dayOfMonth,
            monthOfYear: monthOfYear,
            startDate: startDate,
            endDate: endDate,
            maxOccurrences: maxOccurrences,
            occurrencesCompleted: occurrencesCompleted,
            executionBehavior: executionBehavior,
            nextRunAt: nextRunAt,
            lastRunAt: lastRunAt,
            lastError: lastError,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String title,
            Value<bool> isActive = const Value.absent(),
            required String frequency,
            Value<int> intervalCount = const Value.absent(),
            Value<String> weekdaysCsv = const Value.absent(),
            Value<int?> dayOfMonth = const Value.absent(),
            Value<int?> monthOfYear = const Value.absent(),
            required DateTime startDate,
            Value<DateTime?> endDate = const Value.absent(),
            Value<int?> maxOccurrences = const Value.absent(),
            Value<int> occurrencesCompleted = const Value.absent(),
            required String executionBehavior,
            Value<DateTime?> nextRunAt = const Value.absent(),
            Value<DateTime?> lastRunAt = const Value.absent(),
            Value<String?> lastError = const Value.absent(),
            required DateTime createdAt,
            required DateTime updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              RecurringWorkflowsCompanion.insert(
            id: id,
            title: title,
            isActive: isActive,
            frequency: frequency,
            intervalCount: intervalCount,
            weekdaysCsv: weekdaysCsv,
            dayOfMonth: dayOfMonth,
            monthOfYear: monthOfYear,
            startDate: startDate,
            endDate: endDate,
            maxOccurrences: maxOccurrences,
            occurrencesCompleted: occurrencesCompleted,
            executionBehavior: executionBehavior,
            nextRunAt: nextRunAt,
            lastRunAt: lastRunAt,
            lastError: lastError,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$RecurringWorkflowsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $RecurringWorkflowsTable,
    RecurringWorkflowRow,
    $$RecurringWorkflowsTableFilterComposer,
    $$RecurringWorkflowsTableOrderingComposer,
    $$RecurringWorkflowsTableAnnotationComposer,
    $$RecurringWorkflowsTableCreateCompanionBuilder,
    $$RecurringWorkflowsTableUpdateCompanionBuilder,
    (
      RecurringWorkflowRow,
      BaseReferences<_$AppDatabase, $RecurringWorkflowsTable,
          RecurringWorkflowRow>
    ),
    RecurringWorkflowRow,
    PrefetchHooks Function()>;
typedef $$RecurringWorkflowStepsTableCreateCompanionBuilder
    = RecurringWorkflowStepsCompanion Function({
  required String id,
  required String workflowId,
  Value<int> sortOrder,
  required String stepType,
  Value<String> amountMode,
  Value<int> amountMinor,
  Value<int?> percentBps,
  Value<Decimal?> units,
  Value<String?> assetBuyBasis,
  Value<Decimal?> unitPriceOverride,
  Value<int> feeMinor,
  Value<String?> accountId,
  Value<String?> toAccountId,
  Value<String?> categoryId,
  Value<String?> toCategoryId,
  Value<String?> assetId,
  Value<String?> memo,
  Value<int> rowid,
});
typedef $$RecurringWorkflowStepsTableUpdateCompanionBuilder
    = RecurringWorkflowStepsCompanion Function({
  Value<String> id,
  Value<String> workflowId,
  Value<int> sortOrder,
  Value<String> stepType,
  Value<String> amountMode,
  Value<int> amountMinor,
  Value<int?> percentBps,
  Value<Decimal?> units,
  Value<String?> assetBuyBasis,
  Value<Decimal?> unitPriceOverride,
  Value<int> feeMinor,
  Value<String?> accountId,
  Value<String?> toAccountId,
  Value<String?> categoryId,
  Value<String?> toCategoryId,
  Value<String?> assetId,
  Value<String?> memo,
  Value<int> rowid,
});

class $$RecurringWorkflowStepsTableFilterComposer
    extends Composer<_$AppDatabase, $RecurringWorkflowStepsTable> {
  $$RecurringWorkflowStepsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get workflowId => $composableBuilder(
      column: $table.workflowId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get sortOrder => $composableBuilder(
      column: $table.sortOrder, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get stepType => $composableBuilder(
      column: $table.stepType, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get amountMode => $composableBuilder(
      column: $table.amountMode, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get amountMinor => $composableBuilder(
      column: $table.amountMinor, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get percentBps => $composableBuilder(
      column: $table.percentBps, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Decimal?, Decimal, String> get units =>
      $composableBuilder(
          column: $table.units,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get assetBuyBasis => $composableBuilder(
      column: $table.assetBuyBasis, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Decimal?, Decimal, String>
      get unitPriceOverride => $composableBuilder(
          column: $table.unitPriceOverride,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<int> get feeMinor => $composableBuilder(
      column: $table.feeMinor, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get accountId => $composableBuilder(
      column: $table.accountId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get toAccountId => $composableBuilder(
      column: $table.toAccountId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get categoryId => $composableBuilder(
      column: $table.categoryId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get toCategoryId => $composableBuilder(
      column: $table.toCategoryId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get assetId => $composableBuilder(
      column: $table.assetId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get memo => $composableBuilder(
      column: $table.memo, builder: (column) => ColumnFilters(column));
}

class $$RecurringWorkflowStepsTableOrderingComposer
    extends Composer<_$AppDatabase, $RecurringWorkflowStepsTable> {
  $$RecurringWorkflowStepsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get workflowId => $composableBuilder(
      column: $table.workflowId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get sortOrder => $composableBuilder(
      column: $table.sortOrder, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get stepType => $composableBuilder(
      column: $table.stepType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get amountMode => $composableBuilder(
      column: $table.amountMode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get amountMinor => $composableBuilder(
      column: $table.amountMinor, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get percentBps => $composableBuilder(
      column: $table.percentBps, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get units => $composableBuilder(
      column: $table.units, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get assetBuyBasis => $composableBuilder(
      column: $table.assetBuyBasis,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get unitPriceOverride => $composableBuilder(
      column: $table.unitPriceOverride,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get feeMinor => $composableBuilder(
      column: $table.feeMinor, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get accountId => $composableBuilder(
      column: $table.accountId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get toAccountId => $composableBuilder(
      column: $table.toAccountId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get categoryId => $composableBuilder(
      column: $table.categoryId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get toCategoryId => $composableBuilder(
      column: $table.toCategoryId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get assetId => $composableBuilder(
      column: $table.assetId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get memo => $composableBuilder(
      column: $table.memo, builder: (column) => ColumnOrderings(column));
}

class $$RecurringWorkflowStepsTableAnnotationComposer
    extends Composer<_$AppDatabase, $RecurringWorkflowStepsTable> {
  $$RecurringWorkflowStepsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get workflowId => $composableBuilder(
      column: $table.workflowId, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<String> get stepType =>
      $composableBuilder(column: $table.stepType, builder: (column) => column);

  GeneratedColumn<String> get amountMode => $composableBuilder(
      column: $table.amountMode, builder: (column) => column);

  GeneratedColumn<int> get amountMinor => $composableBuilder(
      column: $table.amountMinor, builder: (column) => column);

  GeneratedColumn<int> get percentBps => $composableBuilder(
      column: $table.percentBps, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Decimal?, String> get units =>
      $composableBuilder(column: $table.units, builder: (column) => column);

  GeneratedColumn<String> get assetBuyBasis => $composableBuilder(
      column: $table.assetBuyBasis, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Decimal?, String> get unitPriceOverride =>
      $composableBuilder(
          column: $table.unitPriceOverride, builder: (column) => column);

  GeneratedColumn<int> get feeMinor =>
      $composableBuilder(column: $table.feeMinor, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get toAccountId => $composableBuilder(
      column: $table.toAccountId, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
      column: $table.categoryId, builder: (column) => column);

  GeneratedColumn<String> get toCategoryId => $composableBuilder(
      column: $table.toCategoryId, builder: (column) => column);

  GeneratedColumn<String> get assetId =>
      $composableBuilder(column: $table.assetId, builder: (column) => column);

  GeneratedColumn<String> get memo =>
      $composableBuilder(column: $table.memo, builder: (column) => column);
}

class $$RecurringWorkflowStepsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $RecurringWorkflowStepsTable,
    RecurringWorkflowStepRow,
    $$RecurringWorkflowStepsTableFilterComposer,
    $$RecurringWorkflowStepsTableOrderingComposer,
    $$RecurringWorkflowStepsTableAnnotationComposer,
    $$RecurringWorkflowStepsTableCreateCompanionBuilder,
    $$RecurringWorkflowStepsTableUpdateCompanionBuilder,
    (
      RecurringWorkflowStepRow,
      BaseReferences<_$AppDatabase, $RecurringWorkflowStepsTable,
          RecurringWorkflowStepRow>
    ),
    RecurringWorkflowStepRow,
    PrefetchHooks Function()> {
  $$RecurringWorkflowStepsTableTableManager(
      _$AppDatabase db, $RecurringWorkflowStepsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RecurringWorkflowStepsTableFilterComposer(
                  $db: db, $table: table),
          createOrderingComposer: () =>
              $$RecurringWorkflowStepsTableOrderingComposer(
                  $db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RecurringWorkflowStepsTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> workflowId = const Value.absent(),
            Value<int> sortOrder = const Value.absent(),
            Value<String> stepType = const Value.absent(),
            Value<String> amountMode = const Value.absent(),
            Value<int> amountMinor = const Value.absent(),
            Value<int?> percentBps = const Value.absent(),
            Value<Decimal?> units = const Value.absent(),
            Value<String?> assetBuyBasis = const Value.absent(),
            Value<Decimal?> unitPriceOverride = const Value.absent(),
            Value<int> feeMinor = const Value.absent(),
            Value<String?> accountId = const Value.absent(),
            Value<String?> toAccountId = const Value.absent(),
            Value<String?> categoryId = const Value.absent(),
            Value<String?> toCategoryId = const Value.absent(),
            Value<String?> assetId = const Value.absent(),
            Value<String?> memo = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              RecurringWorkflowStepsCompanion(
            id: id,
            workflowId: workflowId,
            sortOrder: sortOrder,
            stepType: stepType,
            amountMode: amountMode,
            amountMinor: amountMinor,
            percentBps: percentBps,
            units: units,
            assetBuyBasis: assetBuyBasis,
            unitPriceOverride: unitPriceOverride,
            feeMinor: feeMinor,
            accountId: accountId,
            toAccountId: toAccountId,
            categoryId: categoryId,
            toCategoryId: toCategoryId,
            assetId: assetId,
            memo: memo,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String workflowId,
            Value<int> sortOrder = const Value.absent(),
            required String stepType,
            Value<String> amountMode = const Value.absent(),
            Value<int> amountMinor = const Value.absent(),
            Value<int?> percentBps = const Value.absent(),
            Value<Decimal?> units = const Value.absent(),
            Value<String?> assetBuyBasis = const Value.absent(),
            Value<Decimal?> unitPriceOverride = const Value.absent(),
            Value<int> feeMinor = const Value.absent(),
            Value<String?> accountId = const Value.absent(),
            Value<String?> toAccountId = const Value.absent(),
            Value<String?> categoryId = const Value.absent(),
            Value<String?> toCategoryId = const Value.absent(),
            Value<String?> assetId = const Value.absent(),
            Value<String?> memo = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              RecurringWorkflowStepsCompanion.insert(
            id: id,
            workflowId: workflowId,
            sortOrder: sortOrder,
            stepType: stepType,
            amountMode: amountMode,
            amountMinor: amountMinor,
            percentBps: percentBps,
            units: units,
            assetBuyBasis: assetBuyBasis,
            unitPriceOverride: unitPriceOverride,
            feeMinor: feeMinor,
            accountId: accountId,
            toAccountId: toAccountId,
            categoryId: categoryId,
            toCategoryId: toCategoryId,
            assetId: assetId,
            memo: memo,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$RecurringWorkflowStepsTableProcessedTableManager
    = ProcessedTableManager<
        _$AppDatabase,
        $RecurringWorkflowStepsTable,
        RecurringWorkflowStepRow,
        $$RecurringWorkflowStepsTableFilterComposer,
        $$RecurringWorkflowStepsTableOrderingComposer,
        $$RecurringWorkflowStepsTableAnnotationComposer,
        $$RecurringWorkflowStepsTableCreateCompanionBuilder,
        $$RecurringWorkflowStepsTableUpdateCompanionBuilder,
        (
          RecurringWorkflowStepRow,
          BaseReferences<_$AppDatabase, $RecurringWorkflowStepsTable,
              RecurringWorkflowStepRow>
        ),
        RecurringWorkflowStepRow,
        PrefetchHooks Function()>;
typedef $$CaptureAccountRulesTableCreateCompanionBuilder
    = CaptureAccountRulesCompanion Function({
  required String id,
  required String aliasPattern,
  Value<String> matchTarget,
  required String accountId,
  Value<int> priority,
  Value<bool> isActive,
  required DateTime createdAt,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$CaptureAccountRulesTableUpdateCompanionBuilder
    = CaptureAccountRulesCompanion Function({
  Value<String> id,
  Value<String> aliasPattern,
  Value<String> matchTarget,
  Value<String> accountId,
  Value<int> priority,
  Value<bool> isActive,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$CaptureAccountRulesTableFilterComposer
    extends Composer<_$AppDatabase, $CaptureAccountRulesTable> {
  $$CaptureAccountRulesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get aliasPattern => $composableBuilder(
      column: $table.aliasPattern, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get matchTarget => $composableBuilder(
      column: $table.matchTarget, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get accountId => $composableBuilder(
      column: $table.accountId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get priority => $composableBuilder(
      column: $table.priority, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isActive => $composableBuilder(
      column: $table.isActive, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
          column: $table.createdAt,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
          column: $table.updatedAt,
          builder: (column) => ColumnWithTypeConverterFilters(column));
}

class $$CaptureAccountRulesTableOrderingComposer
    extends Composer<_$AppDatabase, $CaptureAccountRulesTable> {
  $$CaptureAccountRulesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get aliasPattern => $composableBuilder(
      column: $table.aliasPattern,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get matchTarget => $composableBuilder(
      column: $table.matchTarget, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get accountId => $composableBuilder(
      column: $table.accountId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get priority => $composableBuilder(
      column: $table.priority, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isActive => $composableBuilder(
      column: $table.isActive, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$CaptureAccountRulesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CaptureAccountRulesTable> {
  $$CaptureAccountRulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get aliasPattern => $composableBuilder(
      column: $table.aliasPattern, builder: (column) => column);

  GeneratedColumn<String> get matchTarget => $composableBuilder(
      column: $table.matchTarget, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<int> get priority =>
      $composableBuilder(column: $table.priority, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$CaptureAccountRulesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $CaptureAccountRulesTable,
    CaptureAccountRuleRow,
    $$CaptureAccountRulesTableFilterComposer,
    $$CaptureAccountRulesTableOrderingComposer,
    $$CaptureAccountRulesTableAnnotationComposer,
    $$CaptureAccountRulesTableCreateCompanionBuilder,
    $$CaptureAccountRulesTableUpdateCompanionBuilder,
    (
      CaptureAccountRuleRow,
      BaseReferences<_$AppDatabase, $CaptureAccountRulesTable,
          CaptureAccountRuleRow>
    ),
    CaptureAccountRuleRow,
    PrefetchHooks Function()> {
  $$CaptureAccountRulesTableTableManager(
      _$AppDatabase db, $CaptureAccountRulesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CaptureAccountRulesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CaptureAccountRulesTableOrderingComposer(
                  $db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CaptureAccountRulesTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> aliasPattern = const Value.absent(),
            Value<String> matchTarget = const Value.absent(),
            Value<String> accountId = const Value.absent(),
            Value<int> priority = const Value.absent(),
            Value<bool> isActive = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              CaptureAccountRulesCompanion(
            id: id,
            aliasPattern: aliasPattern,
            matchTarget: matchTarget,
            accountId: accountId,
            priority: priority,
            isActive: isActive,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String aliasPattern,
            Value<String> matchTarget = const Value.absent(),
            required String accountId,
            Value<int> priority = const Value.absent(),
            Value<bool> isActive = const Value.absent(),
            required DateTime createdAt,
            required DateTime updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              CaptureAccountRulesCompanion.insert(
            id: id,
            aliasPattern: aliasPattern,
            matchTarget: matchTarget,
            accountId: accountId,
            priority: priority,
            isActive: isActive,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$CaptureAccountRulesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $CaptureAccountRulesTable,
    CaptureAccountRuleRow,
    $$CaptureAccountRulesTableFilterComposer,
    $$CaptureAccountRulesTableOrderingComposer,
    $$CaptureAccountRulesTableAnnotationComposer,
    $$CaptureAccountRulesTableCreateCompanionBuilder,
    $$CaptureAccountRulesTableUpdateCompanionBuilder,
    (
      CaptureAccountRuleRow,
      BaseReferences<_$AppDatabase, $CaptureAccountRulesTable,
          CaptureAccountRuleRow>
    ),
    CaptureAccountRuleRow,
    PrefetchHooks Function()>;
typedef $$CaptureCategoryRulesTableCreateCompanionBuilder
    = CaptureCategoryRulesCompanion Function({
  required String id,
  required String keywordPattern,
  required String categoryId,
  Value<int> priority,
  Value<bool> isActive,
  required DateTime createdAt,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$CaptureCategoryRulesTableUpdateCompanionBuilder
    = CaptureCategoryRulesCompanion Function({
  Value<String> id,
  Value<String> keywordPattern,
  Value<String> categoryId,
  Value<int> priority,
  Value<bool> isActive,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$CaptureCategoryRulesTableFilterComposer
    extends Composer<_$AppDatabase, $CaptureCategoryRulesTable> {
  $$CaptureCategoryRulesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get keywordPattern => $composableBuilder(
      column: $table.keywordPattern,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get categoryId => $composableBuilder(
      column: $table.categoryId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get priority => $composableBuilder(
      column: $table.priority, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isActive => $composableBuilder(
      column: $table.isActive, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
          column: $table.createdAt,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
          column: $table.updatedAt,
          builder: (column) => ColumnWithTypeConverterFilters(column));
}

class $$CaptureCategoryRulesTableOrderingComposer
    extends Composer<_$AppDatabase, $CaptureCategoryRulesTable> {
  $$CaptureCategoryRulesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get keywordPattern => $composableBuilder(
      column: $table.keywordPattern,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get categoryId => $composableBuilder(
      column: $table.categoryId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get priority => $composableBuilder(
      column: $table.priority, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isActive => $composableBuilder(
      column: $table.isActive, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$CaptureCategoryRulesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CaptureCategoryRulesTable> {
  $$CaptureCategoryRulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get keywordPattern => $composableBuilder(
      column: $table.keywordPattern, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
      column: $table.categoryId, builder: (column) => column);

  GeneratedColumn<int> get priority =>
      $composableBuilder(column: $table.priority, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$CaptureCategoryRulesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $CaptureCategoryRulesTable,
    CaptureCategoryRuleRow,
    $$CaptureCategoryRulesTableFilterComposer,
    $$CaptureCategoryRulesTableOrderingComposer,
    $$CaptureCategoryRulesTableAnnotationComposer,
    $$CaptureCategoryRulesTableCreateCompanionBuilder,
    $$CaptureCategoryRulesTableUpdateCompanionBuilder,
    (
      CaptureCategoryRuleRow,
      BaseReferences<_$AppDatabase, $CaptureCategoryRulesTable,
          CaptureCategoryRuleRow>
    ),
    CaptureCategoryRuleRow,
    PrefetchHooks Function()> {
  $$CaptureCategoryRulesTableTableManager(
      _$AppDatabase db, $CaptureCategoryRulesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CaptureCategoryRulesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CaptureCategoryRulesTableOrderingComposer(
                  $db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CaptureCategoryRulesTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> keywordPattern = const Value.absent(),
            Value<String> categoryId = const Value.absent(),
            Value<int> priority = const Value.absent(),
            Value<bool> isActive = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              CaptureCategoryRulesCompanion(
            id: id,
            keywordPattern: keywordPattern,
            categoryId: categoryId,
            priority: priority,
            isActive: isActive,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String keywordPattern,
            required String categoryId,
            Value<int> priority = const Value.absent(),
            Value<bool> isActive = const Value.absent(),
            required DateTime createdAt,
            required DateTime updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              CaptureCategoryRulesCompanion.insert(
            id: id,
            keywordPattern: keywordPattern,
            categoryId: categoryId,
            priority: priority,
            isActive: isActive,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$CaptureCategoryRulesTableProcessedTableManager
    = ProcessedTableManager<
        _$AppDatabase,
        $CaptureCategoryRulesTable,
        CaptureCategoryRuleRow,
        $$CaptureCategoryRulesTableFilterComposer,
        $$CaptureCategoryRulesTableOrderingComposer,
        $$CaptureCategoryRulesTableAnnotationComposer,
        $$CaptureCategoryRulesTableCreateCompanionBuilder,
        $$CaptureCategoryRulesTableUpdateCompanionBuilder,
        (
          CaptureCategoryRuleRow,
          BaseReferences<_$AppDatabase, $CaptureCategoryRulesTable,
              CaptureCategoryRuleRow>
        ),
        CaptureCategoryRuleRow,
        PrefetchHooks Function()>;
typedef $$CapturedNotificationsTableCreateCompanionBuilder
    = CapturedNotificationsCompanion Function({
  required String id,
  required String sourceType,
  Value<String?> packageName,
  Value<String?> appTitle,
  required String rawText,
  required String detectedTxType,
  required int amountMinor,
  required String currency,
  Value<String> merchant,
  Value<String?> matchedAccountId,
  Value<String?> matchedCategoryId,
  Value<String?> fromAccountId,
  Value<String> status,
  Value<String?> postedTransactionId,
  Value<String?> dedupKey,
  required DateTime receivedAt,
  required DateTime createdAt,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$CapturedNotificationsTableUpdateCompanionBuilder
    = CapturedNotificationsCompanion Function({
  Value<String> id,
  Value<String> sourceType,
  Value<String?> packageName,
  Value<String?> appTitle,
  Value<String> rawText,
  Value<String> detectedTxType,
  Value<int> amountMinor,
  Value<String> currency,
  Value<String> merchant,
  Value<String?> matchedAccountId,
  Value<String?> matchedCategoryId,
  Value<String?> fromAccountId,
  Value<String> status,
  Value<String?> postedTransactionId,
  Value<String?> dedupKey,
  Value<DateTime> receivedAt,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$CapturedNotificationsTableFilterComposer
    extends Composer<_$AppDatabase, $CapturedNotificationsTable> {
  $$CapturedNotificationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sourceType => $composableBuilder(
      column: $table.sourceType, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get packageName => $composableBuilder(
      column: $table.packageName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get appTitle => $composableBuilder(
      column: $table.appTitle, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get rawText => $composableBuilder(
      column: $table.rawText, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get detectedTxType => $composableBuilder(
      column: $table.detectedTxType,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get amountMinor => $composableBuilder(
      column: $table.amountMinor, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get currency => $composableBuilder(
      column: $table.currency, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get merchant => $composableBuilder(
      column: $table.merchant, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get matchedAccountId => $composableBuilder(
      column: $table.matchedAccountId,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get matchedCategoryId => $composableBuilder(
      column: $table.matchedCategoryId,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get fromAccountId => $composableBuilder(
      column: $table.fromAccountId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get postedTransactionId => $composableBuilder(
      column: $table.postedTransactionId,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get dedupKey => $composableBuilder(
      column: $table.dedupKey, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get receivedAt =>
      $composableBuilder(
          column: $table.receivedAt,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
          column: $table.createdAt,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
          column: $table.updatedAt,
          builder: (column) => ColumnWithTypeConverterFilters(column));
}

class $$CapturedNotificationsTableOrderingComposer
    extends Composer<_$AppDatabase, $CapturedNotificationsTable> {
  $$CapturedNotificationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sourceType => $composableBuilder(
      column: $table.sourceType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get packageName => $composableBuilder(
      column: $table.packageName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get appTitle => $composableBuilder(
      column: $table.appTitle, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get rawText => $composableBuilder(
      column: $table.rawText, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get detectedTxType => $composableBuilder(
      column: $table.detectedTxType,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get amountMinor => $composableBuilder(
      column: $table.amountMinor, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get currency => $composableBuilder(
      column: $table.currency, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get merchant => $composableBuilder(
      column: $table.merchant, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get matchedAccountId => $composableBuilder(
      column: $table.matchedAccountId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get matchedCategoryId => $composableBuilder(
      column: $table.matchedCategoryId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get fromAccountId => $composableBuilder(
      column: $table.fromAccountId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get postedTransactionId => $composableBuilder(
      column: $table.postedTransactionId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get dedupKey => $composableBuilder(
      column: $table.dedupKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get receivedAt => $composableBuilder(
      column: $table.receivedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$CapturedNotificationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CapturedNotificationsTable> {
  $$CapturedNotificationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sourceType => $composableBuilder(
      column: $table.sourceType, builder: (column) => column);

  GeneratedColumn<String> get packageName => $composableBuilder(
      column: $table.packageName, builder: (column) => column);

  GeneratedColumn<String> get appTitle =>
      $composableBuilder(column: $table.appTitle, builder: (column) => column);

  GeneratedColumn<String> get rawText =>
      $composableBuilder(column: $table.rawText, builder: (column) => column);

  GeneratedColumn<String> get detectedTxType => $composableBuilder(
      column: $table.detectedTxType, builder: (column) => column);

  GeneratedColumn<int> get amountMinor => $composableBuilder(
      column: $table.amountMinor, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<String> get merchant =>
      $composableBuilder(column: $table.merchant, builder: (column) => column);

  GeneratedColumn<String> get matchedAccountId => $composableBuilder(
      column: $table.matchedAccountId, builder: (column) => column);

  GeneratedColumn<String> get matchedCategoryId => $composableBuilder(
      column: $table.matchedCategoryId, builder: (column) => column);

  GeneratedColumn<String> get fromAccountId => $composableBuilder(
      column: $table.fromAccountId, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get postedTransactionId => $composableBuilder(
      column: $table.postedTransactionId, builder: (column) => column);

  GeneratedColumn<String> get dedupKey =>
      $composableBuilder(column: $table.dedupKey, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get receivedAt =>
      $composableBuilder(
          column: $table.receivedAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$CapturedNotificationsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $CapturedNotificationsTable,
    CapturedNotificationRow,
    $$CapturedNotificationsTableFilterComposer,
    $$CapturedNotificationsTableOrderingComposer,
    $$CapturedNotificationsTableAnnotationComposer,
    $$CapturedNotificationsTableCreateCompanionBuilder,
    $$CapturedNotificationsTableUpdateCompanionBuilder,
    (
      CapturedNotificationRow,
      BaseReferences<_$AppDatabase, $CapturedNotificationsTable,
          CapturedNotificationRow>
    ),
    CapturedNotificationRow,
    PrefetchHooks Function()> {
  $$CapturedNotificationsTableTableManager(
      _$AppDatabase db, $CapturedNotificationsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CapturedNotificationsTableFilterComposer(
                  $db: db, $table: table),
          createOrderingComposer: () =>
              $$CapturedNotificationsTableOrderingComposer(
                  $db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CapturedNotificationsTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> sourceType = const Value.absent(),
            Value<String?> packageName = const Value.absent(),
            Value<String?> appTitle = const Value.absent(),
            Value<String> rawText = const Value.absent(),
            Value<String> detectedTxType = const Value.absent(),
            Value<int> amountMinor = const Value.absent(),
            Value<String> currency = const Value.absent(),
            Value<String> merchant = const Value.absent(),
            Value<String?> matchedAccountId = const Value.absent(),
            Value<String?> matchedCategoryId = const Value.absent(),
            Value<String?> fromAccountId = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<String?> postedTransactionId = const Value.absent(),
            Value<String?> dedupKey = const Value.absent(),
            Value<DateTime> receivedAt = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              CapturedNotificationsCompanion(
            id: id,
            sourceType: sourceType,
            packageName: packageName,
            appTitle: appTitle,
            rawText: rawText,
            detectedTxType: detectedTxType,
            amountMinor: amountMinor,
            currency: currency,
            merchant: merchant,
            matchedAccountId: matchedAccountId,
            matchedCategoryId: matchedCategoryId,
            fromAccountId: fromAccountId,
            status: status,
            postedTransactionId: postedTransactionId,
            dedupKey: dedupKey,
            receivedAt: receivedAt,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String sourceType,
            Value<String?> packageName = const Value.absent(),
            Value<String?> appTitle = const Value.absent(),
            required String rawText,
            required String detectedTxType,
            required int amountMinor,
            required String currency,
            Value<String> merchant = const Value.absent(),
            Value<String?> matchedAccountId = const Value.absent(),
            Value<String?> matchedCategoryId = const Value.absent(),
            Value<String?> fromAccountId = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<String?> postedTransactionId = const Value.absent(),
            Value<String?> dedupKey = const Value.absent(),
            required DateTime receivedAt,
            required DateTime createdAt,
            required DateTime updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              CapturedNotificationsCompanion.insert(
            id: id,
            sourceType: sourceType,
            packageName: packageName,
            appTitle: appTitle,
            rawText: rawText,
            detectedTxType: detectedTxType,
            amountMinor: amountMinor,
            currency: currency,
            merchant: merchant,
            matchedAccountId: matchedAccountId,
            matchedCategoryId: matchedCategoryId,
            fromAccountId: fromAccountId,
            status: status,
            postedTransactionId: postedTransactionId,
            dedupKey: dedupKey,
            receivedAt: receivedAt,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$CapturedNotificationsTableProcessedTableManager
    = ProcessedTableManager<
        _$AppDatabase,
        $CapturedNotificationsTable,
        CapturedNotificationRow,
        $$CapturedNotificationsTableFilterComposer,
        $$CapturedNotificationsTableOrderingComposer,
        $$CapturedNotificationsTableAnnotationComposer,
        $$CapturedNotificationsTableCreateCompanionBuilder,
        $$CapturedNotificationsTableUpdateCompanionBuilder,
        (
          CapturedNotificationRow,
          BaseReferences<_$AppDatabase, $CapturedNotificationsTable,
              CapturedNotificationRow>
        ),
        CapturedNotificationRow,
        PrefetchHooks Function()>;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$AccountsTableTableManager get accounts =>
      $$AccountsTableTableManager(_db, _db.accounts);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db, _db.categories);
  $$AssetsTableTableManager get assets =>
      $$AssetsTableTableManager(_db, _db.assets);
  $$TransactionsTableTableManager get transactions =>
      $$TransactionsTableTableManager(_db, _db.transactions);
  $$LedgerEntriesTableTableManager get ledgerEntries =>
      $$LedgerEntriesTableTableManager(_db, _db.ledgerEntries);
  $$AssetLotsOrPositionsTableTableManager get assetLotsOrPositions =>
      $$AssetLotsOrPositionsTableTableManager(_db, _db.assetLotsOrPositions);
  $$AssetTradeRecordsTableTableManager get assetTradeRecords =>
      $$AssetTradeRecordsTableTableManager(_db, _db.assetTradeRecords);
  $$FxRatesTableTableManager get fxRates =>
      $$FxRatesTableTableManager(_db, _db.fxRates);
  $$SplitTemplatesTableTableManager get splitTemplates =>
      $$SplitTemplatesTableTableManager(_db, _db.splitTemplates);
  $$SplitTemplateItemsTableTableManager get splitTemplateItems =>
      $$SplitTemplateItemsTableTableManager(_db, _db.splitTemplateItems);
  $$AppSettingsTableTableManager get appSettings =>
      $$AppSettingsTableTableManager(_db, _db.appSettings);
  $$RecurringWorkflowsTableTableManager get recurringWorkflows =>
      $$RecurringWorkflowsTableTableManager(_db, _db.recurringWorkflows);
  $$RecurringWorkflowStepsTableTableManager get recurringWorkflowSteps =>
      $$RecurringWorkflowStepsTableTableManager(
          _db, _db.recurringWorkflowSteps);
  $$CaptureAccountRulesTableTableManager get captureAccountRules =>
      $$CaptureAccountRulesTableTableManager(_db, _db.captureAccountRules);
  $$CaptureCategoryRulesTableTableManager get captureCategoryRules =>
      $$CaptureCategoryRulesTableTableManager(_db, _db.captureCategoryRules);
  $$CapturedNotificationsTableTableManager get capturedNotifications =>
      $$CapturedNotificationsTableTableManager(_db, _db.capturedNotifications);
}
