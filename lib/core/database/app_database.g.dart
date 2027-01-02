// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $JobCheckpointsTable extends JobCheckpoints with TableInfo<$JobCheckpointsTable, JobCheckpoint> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $JobCheckpointsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stepMeta = const VerificationMeta('step');
  @override
  late final GeneratedColumn<int> step = GeneratedColumn<int>(
    'step',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _resumesMeta = const VerificationMeta('resumes');
  @override
  late final GeneratedColumn<int> resumes = GeneratedColumn<int>(
    'resumes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [kind, step, resumes, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'job_checkpoints';
  @override
  VerificationContext validateIntegrity(Insertable<JobCheckpoint> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('kind')) {
      context.handle(_kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('step')) {
      context.handle(_stepMeta, step.isAcceptableOrUnknown(data['step']!, _stepMeta));
    } else if (isInserting) {
      context.missing(_stepMeta);
    }
    if (data.containsKey('resumes')) {
      context.handle(_resumesMeta, resumes.isAcceptableOrUnknown(data['resumes']!, _resumesMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta, updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {kind};
  @override
  JobCheckpoint map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return JobCheckpoint(
      kind: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      step: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}step'])!,
      resumes: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}resumes'])!,
      updatedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $JobCheckpointsTable createAlias(String alias) {
    return $JobCheckpointsTable(attachedDatabase, alias);
  }
}

class JobCheckpoint extends DataClass implements Insertable<JobCheckpoint> {
  /// The job kind, for example `self_test.long`.
  final String kind;

  /// The last finished step.
  final int step;

  /// How many times the job has continued from a checkpoint.
  final int resumes;

  /// Milliseconds since the epoch, UTC.
  final int updatedAt;
  const JobCheckpoint({required this.kind, required this.step, required this.resumes, required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['kind'] = Variable<String>(kind);
    map['step'] = Variable<int>(step);
    map['resumes'] = Variable<int>(resumes);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  JobCheckpointsCompanion toCompanion(bool nullToAbsent) {
    return JobCheckpointsCompanion(
      kind: Value(kind),
      step: Value(step),
      resumes: Value(resumes),
      updatedAt: Value(updatedAt),
    );
  }

  factory JobCheckpoint.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return JobCheckpoint(
      kind: serializer.fromJson<String>(json['kind']),
      step: serializer.fromJson<int>(json['step']),
      resumes: serializer.fromJson<int>(json['resumes']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'kind': serializer.toJson<String>(kind),
      'step': serializer.toJson<int>(step),
      'resumes': serializer.toJson<int>(resumes),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  JobCheckpoint copyWith({String? kind, int? step, int? resumes, int? updatedAt}) => JobCheckpoint(
    kind: kind ?? this.kind,
    step: step ?? this.step,
    resumes: resumes ?? this.resumes,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  JobCheckpoint copyWithCompanion(JobCheckpointsCompanion data) {
    return JobCheckpoint(
      kind: data.kind.present ? data.kind.value : this.kind,
      step: data.step.present ? data.step.value : this.step,
      resumes: data.resumes.present ? data.resumes.value : this.resumes,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('JobCheckpoint(')
          ..write('kind: $kind, ')
          ..write('step: $step, ')
          ..write('resumes: $resumes, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(kind, step, resumes, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is JobCheckpoint &&
          other.kind == this.kind &&
          other.step == this.step &&
          other.resumes == this.resumes &&
          other.updatedAt == this.updatedAt);
}

class JobCheckpointsCompanion extends UpdateCompanion<JobCheckpoint> {
  final Value<String> kind;
  final Value<int> step;
  final Value<int> resumes;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const JobCheckpointsCompanion({
    this.kind = const Value.absent(),
    this.step = const Value.absent(),
    this.resumes = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  JobCheckpointsCompanion.insert({
    required String kind,
    required int step,
    this.resumes = const Value.absent(),
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : kind = Value(kind),
       step = Value(step),
       updatedAt = Value(updatedAt);
  static Insertable<JobCheckpoint> custom({
    Expression<String>? kind,
    Expression<int>? step,
    Expression<int>? resumes,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (kind != null) 'kind': kind,
      if (step != null) 'step': step,
      if (resumes != null) 'resumes': resumes,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  JobCheckpointsCompanion copyWith({
    Value<String>? kind,
    Value<int>? step,
    Value<int>? resumes,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return JobCheckpointsCompanion(
      kind: kind ?? this.kind,
      step: step ?? this.step,
      resumes: resumes ?? this.resumes,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (step.present) {
      map['step'] = Variable<int>(step.value);
    }
    if (resumes.present) {
      map['resumes'] = Variable<int>(resumes.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('JobCheckpointsCompanion(')
          ..write('kind: $kind, ')
          ..write('step: $step, ')
          ..write('resumes: $resumes, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AppSettingsTable extends AppSettings with TableInfo<$AppSettingsTable, AppSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_settings';
  @override
  VerificationContext validateIntegrity(Insertable<AppSetting> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(_keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(_valueMeta, value.isAcceptableOrUnknown(data['value']!, _valueMeta));
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta, updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  AppSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppSetting(
      key: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      value: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}value'])!,
      updatedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $AppSettingsTable createAlias(String alias) {
    return $AppSettingsTable(attachedDatabase, alias);
  }
}

class AppSetting extends DataClass implements Insertable<AppSetting> {
  final String key;
  final String value;

  /// Milliseconds since the epoch, UTC.
  final int updatedAt;
  const AppSetting({required this.key, required this.value, required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  AppSettingsCompanion toCompanion(bool nullToAbsent) {
    return AppSettingsCompanion(key: Value(key), value: Value(value), updatedAt: Value(updatedAt));
  }

  factory AppSetting.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppSetting(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  AppSetting copyWith({String? key, String? value, int? updatedAt}) =>
      AppSetting(key: key ?? this.key, value: value ?? this.value, updatedAt: updatedAt ?? this.updatedAt);
  AppSetting copyWithCompanion(AppSettingsCompanion data) {
    return AppSetting(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppSetting(')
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
      (other is AppSetting && other.key == this.key && other.value == this.value && other.updatedAt == this.updatedAt);
}

class AppSettingsCompanion extends UpdateCompanion<AppSetting> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> updatedAt;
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
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value),
       updatedAt = Value(updatedAt);
  static Insertable<AppSetting> custom({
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

  AppSettingsCompanion copyWith({Value<String>? key, Value<String>? value, Value<int>? updatedAt, Value<int>? rowid}) {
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
      map['updated_at'] = Variable<int>(updatedAt.value);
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

class $AccountsTable extends Accounts with TableInfo<$AccountsTable, Account> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AccountsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    check: () => kind.isIn(const [
      'bank',
      'credit_card',
      'cash',
      'category',
      'income',
      'loan',
      'adjustment',
      'write_off',
      'opening',
      'debt',
    ]),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bankNameMeta = const VerificationMeta('bankName');
  @override
  late final GeneratedColumn<String> bankName = GeneratedColumn<String>(
    'bank_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bankCodeMeta = const VerificationMeta('bankCode');
  @override
  late final GeneratedColumn<String> bankCode = GeneratedColumn<String>(
    'bank_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _last4Meta = const VerificationMeta('last4');
  @override
  late final GeneratedColumn<String> last4 = GeneratedColumn<String>(
    'last4',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _billDueDayMeta = const VerificationMeta('billDueDay');
  @override
  late final GeneratedColumn<int> billDueDay = GeneratedColumn<int>(
    'bill_due_day',
    aliasedName,
    true,
    check: () => ComparableExpr(billDueDay).isBetweenValues(1, 31),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _billPayDaysMeta = const VerificationMeta('billPayDays');
  @override
  late final GeneratedColumn<int> billPayDays = GeneratedColumn<int>(
    'bill_pay_days',
    aliasedName,
    true,
    check: () => ComparableExpr(billPayDays).isBetweenValues(1, 27),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _alertEmailMeta = const VerificationMeta('alertEmail');
  @override
  late final GeneratedColumn<String> alertEmail = GeneratedColumn<String>(
    'alert_email',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isDefaultMeta = const VerificationMeta('isDefault');
  @override
  late final GeneratedColumn<bool> isDefault = GeneratedColumn<bool>(
    'is_default',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_default" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _forFamilyMeta = const VerificationMeta('forFamily');
  @override
  late final GeneratedColumn<bool> forFamily = GeneratedColumn<bool>(
    'for_family',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("for_family" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _removedAtMeta = const VerificationMeta('removedAt');
  @override
  late final GeneratedColumn<int> removedAt = GeneratedColumn<int>(
    'removed_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    kind,
    name,
    bankName,
    bankCode,
    last4,
    billDueDay,
    billPayDays,
    alertEmail,
    isDefault,
    forFamily,
    createdAt,
    removedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'accounts';
  @override
  VerificationContext validateIntegrity(Insertable<Account> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(_kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('bank_name')) {
      context.handle(_bankNameMeta, bankName.isAcceptableOrUnknown(data['bank_name']!, _bankNameMeta));
    }
    if (data.containsKey('bank_code')) {
      context.handle(_bankCodeMeta, bankCode.isAcceptableOrUnknown(data['bank_code']!, _bankCodeMeta));
    }
    if (data.containsKey('last4')) {
      context.handle(_last4Meta, last4.isAcceptableOrUnknown(data['last4']!, _last4Meta));
    }
    if (data.containsKey('bill_due_day')) {
      context.handle(_billDueDayMeta, billDueDay.isAcceptableOrUnknown(data['bill_due_day']!, _billDueDayMeta));
    }
    if (data.containsKey('bill_pay_days')) {
      context.handle(_billPayDaysMeta, billPayDays.isAcceptableOrUnknown(data['bill_pay_days']!, _billPayDaysMeta));
    }
    if (data.containsKey('alert_email')) {
      context.handle(_alertEmailMeta, alertEmail.isAcceptableOrUnknown(data['alert_email']!, _alertEmailMeta));
    }
    if (data.containsKey('is_default')) {
      context.handle(_isDefaultMeta, isDefault.isAcceptableOrUnknown(data['is_default']!, _isDefaultMeta));
    }
    if (data.containsKey('for_family')) {
      context.handle(_forFamilyMeta, forFamily.isAcceptableOrUnknown(data['for_family']!, _forFamilyMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('removed_at')) {
      context.handle(_removedAtMeta, removedAt.isAcceptableOrUnknown(data['removed_at']!, _removedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Account map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Account(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      kind: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      bankName: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}bank_name']),
      bankCode: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}bank_code']),
      last4: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}last4']),
      billDueDay: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}bill_due_day']),
      billPayDays: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}bill_pay_days']),
      alertEmail: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}alert_email']),
      isDefault: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}is_default'])!,
      forFamily: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}for_family'])!,
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
      removedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}removed_at']),
    );
  }

  @override
  $AccountsTable createAlias(String alias) {
    return $AccountsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class Account extends DataClass implements Insertable<Account> {
  final String id;

  /// bank, credit_card, cash, category, income, loan, adjustment, write_off,
  /// opening.
  final String kind;

  /// The nickname, such as Primary or Kiwi; the plain name for built-in
  /// accounts and categories.
  final String name;

  /// The bank as chosen from the list or typed, such as Federal Bank (banks
  /// and cards). Kept as text because two list entries can share one sender
  /// code, and a bank typed by hand has none.
  final String? bankName;

  /// The six-letter SMS sender code, such as FEDBNK (banks and cards).
  final String? bankCode;

  /// Last four digits of the account or card number. A bank account can have
  /// only its last three (owner, 1 Dec 2026).
  final String? last4;

  /// The day of the month a credit card's bill is due, 1 to 31; a shorter
  /// month uses its last day (owner, 23 Nov 2026). Null when not set.
  final int? billDueDay;

  /// How many days after the billing date a credit card's bill must be
  /// paid by, 1 to 27, as the bank's statement says (owner, 13 Dec 2026).
  /// Null when not set: the bill is due on its billing date.
  final int? billPayDays;

  /// The address the bank sends its alert emails to, in lower case (banks
  /// and cards; Phase 6, owner, 8 Dec 2026). Optional. Only bank emails sent
  /// to a saved address are read.
  final String? alertEmail;
  final bool isDefault;

  /// Used for family: new payments from it start as "Not my spending"
  /// (owner, 29 Dec 2026).
  final bool forFamily;
  final int createdAt;

  /// Removed accounts keep their past transactions (no archived state).
  final int? removedAt;
  const Account({
    required this.id,
    required this.kind,
    required this.name,
    this.bankName,
    this.bankCode,
    this.last4,
    this.billDueDay,
    this.billPayDays,
    this.alertEmail,
    required this.isDefault,
    required this.forFamily,
    required this.createdAt,
    this.removedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['kind'] = Variable<String>(kind);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || bankName != null) {
      map['bank_name'] = Variable<String>(bankName);
    }
    if (!nullToAbsent || bankCode != null) {
      map['bank_code'] = Variable<String>(bankCode);
    }
    if (!nullToAbsent || last4 != null) {
      map['last4'] = Variable<String>(last4);
    }
    if (!nullToAbsent || billDueDay != null) {
      map['bill_due_day'] = Variable<int>(billDueDay);
    }
    if (!nullToAbsent || billPayDays != null) {
      map['bill_pay_days'] = Variable<int>(billPayDays);
    }
    if (!nullToAbsent || alertEmail != null) {
      map['alert_email'] = Variable<String>(alertEmail);
    }
    map['is_default'] = Variable<bool>(isDefault);
    map['for_family'] = Variable<bool>(forFamily);
    map['created_at'] = Variable<int>(createdAt);
    if (!nullToAbsent || removedAt != null) {
      map['removed_at'] = Variable<int>(removedAt);
    }
    return map;
  }

  AccountsCompanion toCompanion(bool nullToAbsent) {
    return AccountsCompanion(
      id: Value(id),
      kind: Value(kind),
      name: Value(name),
      bankName: bankName == null && nullToAbsent ? const Value.absent() : Value(bankName),
      bankCode: bankCode == null && nullToAbsent ? const Value.absent() : Value(bankCode),
      last4: last4 == null && nullToAbsent ? const Value.absent() : Value(last4),
      billDueDay: billDueDay == null && nullToAbsent ? const Value.absent() : Value(billDueDay),
      billPayDays: billPayDays == null && nullToAbsent ? const Value.absent() : Value(billPayDays),
      alertEmail: alertEmail == null && nullToAbsent ? const Value.absent() : Value(alertEmail),
      isDefault: Value(isDefault),
      forFamily: Value(forFamily),
      createdAt: Value(createdAt),
      removedAt: removedAt == null && nullToAbsent ? const Value.absent() : Value(removedAt),
    );
  }

  factory Account.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Account(
      id: serializer.fromJson<String>(json['id']),
      kind: serializer.fromJson<String>(json['kind']),
      name: serializer.fromJson<String>(json['name']),
      bankName: serializer.fromJson<String?>(json['bankName']),
      bankCode: serializer.fromJson<String?>(json['bankCode']),
      last4: serializer.fromJson<String?>(json['last4']),
      billDueDay: serializer.fromJson<int?>(json['billDueDay']),
      billPayDays: serializer.fromJson<int?>(json['billPayDays']),
      alertEmail: serializer.fromJson<String?>(json['alertEmail']),
      isDefault: serializer.fromJson<bool>(json['isDefault']),
      forFamily: serializer.fromJson<bool>(json['forFamily']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      removedAt: serializer.fromJson<int?>(json['removedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'kind': serializer.toJson<String>(kind),
      'name': serializer.toJson<String>(name),
      'bankName': serializer.toJson<String?>(bankName),
      'bankCode': serializer.toJson<String?>(bankCode),
      'last4': serializer.toJson<String?>(last4),
      'billDueDay': serializer.toJson<int?>(billDueDay),
      'billPayDays': serializer.toJson<int?>(billPayDays),
      'alertEmail': serializer.toJson<String?>(alertEmail),
      'isDefault': serializer.toJson<bool>(isDefault),
      'forFamily': serializer.toJson<bool>(forFamily),
      'createdAt': serializer.toJson<int>(createdAt),
      'removedAt': serializer.toJson<int?>(removedAt),
    };
  }

  Account copyWith({
    String? id,
    String? kind,
    String? name,
    Value<String?> bankName = const Value.absent(),
    Value<String?> bankCode = const Value.absent(),
    Value<String?> last4 = const Value.absent(),
    Value<int?> billDueDay = const Value.absent(),
    Value<int?> billPayDays = const Value.absent(),
    Value<String?> alertEmail = const Value.absent(),
    bool? isDefault,
    bool? forFamily,
    int? createdAt,
    Value<int?> removedAt = const Value.absent(),
  }) => Account(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    name: name ?? this.name,
    bankName: bankName.present ? bankName.value : this.bankName,
    bankCode: bankCode.present ? bankCode.value : this.bankCode,
    last4: last4.present ? last4.value : this.last4,
    billDueDay: billDueDay.present ? billDueDay.value : this.billDueDay,
    billPayDays: billPayDays.present ? billPayDays.value : this.billPayDays,
    alertEmail: alertEmail.present ? alertEmail.value : this.alertEmail,
    isDefault: isDefault ?? this.isDefault,
    forFamily: forFamily ?? this.forFamily,
    createdAt: createdAt ?? this.createdAt,
    removedAt: removedAt.present ? removedAt.value : this.removedAt,
  );
  Account copyWithCompanion(AccountsCompanion data) {
    return Account(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      name: data.name.present ? data.name.value : this.name,
      bankName: data.bankName.present ? data.bankName.value : this.bankName,
      bankCode: data.bankCode.present ? data.bankCode.value : this.bankCode,
      last4: data.last4.present ? data.last4.value : this.last4,
      billDueDay: data.billDueDay.present ? data.billDueDay.value : this.billDueDay,
      billPayDays: data.billPayDays.present ? data.billPayDays.value : this.billPayDays,
      alertEmail: data.alertEmail.present ? data.alertEmail.value : this.alertEmail,
      isDefault: data.isDefault.present ? data.isDefault.value : this.isDefault,
      forFamily: data.forFamily.present ? data.forFamily.value : this.forFamily,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      removedAt: data.removedAt.present ? data.removedAt.value : this.removedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Account(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('name: $name, ')
          ..write('bankName: $bankName, ')
          ..write('bankCode: $bankCode, ')
          ..write('last4: $last4, ')
          ..write('billDueDay: $billDueDay, ')
          ..write('billPayDays: $billPayDays, ')
          ..write('alertEmail: $alertEmail, ')
          ..write('isDefault: $isDefault, ')
          ..write('forFamily: $forFamily, ')
          ..write('createdAt: $createdAt, ')
          ..write('removedAt: $removedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    kind,
    name,
    bankName,
    bankCode,
    last4,
    billDueDay,
    billPayDays,
    alertEmail,
    isDefault,
    forFamily,
    createdAt,
    removedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Account &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.name == this.name &&
          other.bankName == this.bankName &&
          other.bankCode == this.bankCode &&
          other.last4 == this.last4 &&
          other.billDueDay == this.billDueDay &&
          other.billPayDays == this.billPayDays &&
          other.alertEmail == this.alertEmail &&
          other.isDefault == this.isDefault &&
          other.forFamily == this.forFamily &&
          other.createdAt == this.createdAt &&
          other.removedAt == this.removedAt);
}

class AccountsCompanion extends UpdateCompanion<Account> {
  final Value<String> id;
  final Value<String> kind;
  final Value<String> name;
  final Value<String?> bankName;
  final Value<String?> bankCode;
  final Value<String?> last4;
  final Value<int?> billDueDay;
  final Value<int?> billPayDays;
  final Value<String?> alertEmail;
  final Value<bool> isDefault;
  final Value<bool> forFamily;
  final Value<int> createdAt;
  final Value<int?> removedAt;
  final Value<int> rowid;
  const AccountsCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.name = const Value.absent(),
    this.bankName = const Value.absent(),
    this.bankCode = const Value.absent(),
    this.last4 = const Value.absent(),
    this.billDueDay = const Value.absent(),
    this.billPayDays = const Value.absent(),
    this.alertEmail = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.forFamily = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.removedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AccountsCompanion.insert({
    required String id,
    required String kind,
    required String name,
    this.bankName = const Value.absent(),
    this.bankCode = const Value.absent(),
    this.last4 = const Value.absent(),
    this.billDueDay = const Value.absent(),
    this.billPayDays = const Value.absent(),
    this.alertEmail = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.forFamily = const Value.absent(),
    required int createdAt,
    this.removedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       kind = Value(kind),
       name = Value(name),
       createdAt = Value(createdAt);
  static Insertable<Account> custom({
    Expression<String>? id,
    Expression<String>? kind,
    Expression<String>? name,
    Expression<String>? bankName,
    Expression<String>? bankCode,
    Expression<String>? last4,
    Expression<int>? billDueDay,
    Expression<int>? billPayDays,
    Expression<String>? alertEmail,
    Expression<bool>? isDefault,
    Expression<bool>? forFamily,
    Expression<int>? createdAt,
    Expression<int>? removedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (name != null) 'name': name,
      if (bankName != null) 'bank_name': bankName,
      if (bankCode != null) 'bank_code': bankCode,
      if (last4 != null) 'last4': last4,
      if (billDueDay != null) 'bill_due_day': billDueDay,
      if (billPayDays != null) 'bill_pay_days': billPayDays,
      if (alertEmail != null) 'alert_email': alertEmail,
      if (isDefault != null) 'is_default': isDefault,
      if (forFamily != null) 'for_family': forFamily,
      if (createdAt != null) 'created_at': createdAt,
      if (removedAt != null) 'removed_at': removedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AccountsCompanion copyWith({
    Value<String>? id,
    Value<String>? kind,
    Value<String>? name,
    Value<String?>? bankName,
    Value<String?>? bankCode,
    Value<String?>? last4,
    Value<int?>? billDueDay,
    Value<int?>? billPayDays,
    Value<String?>? alertEmail,
    Value<bool>? isDefault,
    Value<bool>? forFamily,
    Value<int>? createdAt,
    Value<int?>? removedAt,
    Value<int>? rowid,
  }) {
    return AccountsCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      name: name ?? this.name,
      bankName: bankName ?? this.bankName,
      bankCode: bankCode ?? this.bankCode,
      last4: last4 ?? this.last4,
      billDueDay: billDueDay ?? this.billDueDay,
      billPayDays: billPayDays ?? this.billPayDays,
      alertEmail: alertEmail ?? this.alertEmail,
      isDefault: isDefault ?? this.isDefault,
      forFamily: forFamily ?? this.forFamily,
      createdAt: createdAt ?? this.createdAt,
      removedAt: removedAt ?? this.removedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (bankName.present) {
      map['bank_name'] = Variable<String>(bankName.value);
    }
    if (bankCode.present) {
      map['bank_code'] = Variable<String>(bankCode.value);
    }
    if (last4.present) {
      map['last4'] = Variable<String>(last4.value);
    }
    if (billDueDay.present) {
      map['bill_due_day'] = Variable<int>(billDueDay.value);
    }
    if (billPayDays.present) {
      map['bill_pay_days'] = Variable<int>(billPayDays.value);
    }
    if (alertEmail.present) {
      map['alert_email'] = Variable<String>(alertEmail.value);
    }
    if (isDefault.present) {
      map['is_default'] = Variable<bool>(isDefault.value);
    }
    if (forFamily.present) {
      map['for_family'] = Variable<bool>(forFamily.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (removedAt.present) {
      map['removed_at'] = Variable<int>(removedAt.value);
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
          ..write('kind: $kind, ')
          ..write('name: $name, ')
          ..write('bankName: $bankName, ')
          ..write('bankCode: $bankCode, ')
          ..write('last4: $last4, ')
          ..write('billDueDay: $billDueDay, ')
          ..write('billPayDays: $billPayDays, ')
          ..write('alertEmail: $alertEmail, ')
          ..write('isDefault: $isDefault, ')
          ..write('forFamily: $forFamily, ')
          ..write('createdAt: $createdAt, ')
          ..write('removedAt: $removedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OwnUpiIdsTable extends OwnUpiIds with TableInfo<$OwnUpiIdsTable, UpiIdRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OwnUpiIdsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _upiIdMeta = const VerificationMeta('upiId');
  @override
  late final GeneratedColumn<String> upiId = GeneratedColumn<String>(
    'upi_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta('accountId');
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES accounts (id)'),
  );
  static const VerificationMeta _shownAtMeta = const VerificationMeta('shownAt');
  @override
  late final GeneratedColumn<int> shownAt = GeneratedColumn<int>(
    'shown_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [upiId, accountId, shownAt, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'own_upi_ids';
  @override
  VerificationContext validateIntegrity(Insertable<UpiIdRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('upi_id')) {
      context.handle(_upiIdMeta, upiId.isAcceptableOrUnknown(data['upi_id']!, _upiIdMeta));
    } else if (isInserting) {
      context.missing(_upiIdMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(_accountIdMeta, accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta));
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('shown_at')) {
      context.handle(_shownAtMeta, shownAt.isAcceptableOrUnknown(data['shown_at']!, _shownAtMeta));
    } else if (isInserting) {
      context.missing(_shownAtMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {upiId};
  @override
  UpiIdRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UpiIdRow(
      upiId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}upi_id'])!,
      accountId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}account_id'])!,
      shownAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}shown_at'])!,
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $OwnUpiIdsTable createAlias(String alias) {
    return $OwnUpiIdsTable(attachedDatabase, alias);
  }
}

class UpiIdRow extends DataClass implements Insertable<UpiIdRow> {
  /// In lower case, such as asha@okexample. One ID pays into one account.
  final String upiId;
  final String accountId;

  /// When its QR was last shown, in UTC milliseconds: the newest shows first
  /// next time.
  final int shownAt;
  final int createdAt;
  const UpiIdRow({required this.upiId, required this.accountId, required this.shownAt, required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['upi_id'] = Variable<String>(upiId);
    map['account_id'] = Variable<String>(accountId);
    map['shown_at'] = Variable<int>(shownAt);
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  OwnUpiIdsCompanion toCompanion(bool nullToAbsent) {
    return OwnUpiIdsCompanion(
      upiId: Value(upiId),
      accountId: Value(accountId),
      shownAt: Value(shownAt),
      createdAt: Value(createdAt),
    );
  }

  factory UpiIdRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UpiIdRow(
      upiId: serializer.fromJson<String>(json['upiId']),
      accountId: serializer.fromJson<String>(json['accountId']),
      shownAt: serializer.fromJson<int>(json['shownAt']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'upiId': serializer.toJson<String>(upiId),
      'accountId': serializer.toJson<String>(accountId),
      'shownAt': serializer.toJson<int>(shownAt),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  UpiIdRow copyWith({String? upiId, String? accountId, int? shownAt, int? createdAt}) => UpiIdRow(
    upiId: upiId ?? this.upiId,
    accountId: accountId ?? this.accountId,
    shownAt: shownAt ?? this.shownAt,
    createdAt: createdAt ?? this.createdAt,
  );
  UpiIdRow copyWithCompanion(OwnUpiIdsCompanion data) {
    return UpiIdRow(
      upiId: data.upiId.present ? data.upiId.value : this.upiId,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      shownAt: data.shownAt.present ? data.shownAt.value : this.shownAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UpiIdRow(')
          ..write('upiId: $upiId, ')
          ..write('accountId: $accountId, ')
          ..write('shownAt: $shownAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(upiId, accountId, shownAt, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UpiIdRow &&
          other.upiId == this.upiId &&
          other.accountId == this.accountId &&
          other.shownAt == this.shownAt &&
          other.createdAt == this.createdAt);
}

class OwnUpiIdsCompanion extends UpdateCompanion<UpiIdRow> {
  final Value<String> upiId;
  final Value<String> accountId;
  final Value<int> shownAt;
  final Value<int> createdAt;
  final Value<int> rowid;
  const OwnUpiIdsCompanion({
    this.upiId = const Value.absent(),
    this.accountId = const Value.absent(),
    this.shownAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OwnUpiIdsCompanion.insert({
    required String upiId,
    required String accountId,
    required int shownAt,
    required int createdAt,
    this.rowid = const Value.absent(),
  }) : upiId = Value(upiId),
       accountId = Value(accountId),
       shownAt = Value(shownAt),
       createdAt = Value(createdAt);
  static Insertable<UpiIdRow> custom({
    Expression<String>? upiId,
    Expression<String>? accountId,
    Expression<int>? shownAt,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (upiId != null) 'upi_id': upiId,
      if (accountId != null) 'account_id': accountId,
      if (shownAt != null) 'shown_at': shownAt,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OwnUpiIdsCompanion copyWith({
    Value<String>? upiId,
    Value<String>? accountId,
    Value<int>? shownAt,
    Value<int>? createdAt,
    Value<int>? rowid,
  }) {
    return OwnUpiIdsCompanion(
      upiId: upiId ?? this.upiId,
      accountId: accountId ?? this.accountId,
      shownAt: shownAt ?? this.shownAt,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (upiId.present) {
      map['upi_id'] = Variable<String>(upiId.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (shownAt.present) {
      map['shown_at'] = Variable<int>(shownAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OwnUpiIdsCompanion(')
          ..write('upiId: $upiId, ')
          ..write('accountId: $accountId, ')
          ..write('shownAt: $shownAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CategoriesTable extends Categories with TableInfo<$CategoriesTable, Category> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta('accountId');
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES accounts (id)'),
  );
  static const VerificationMeta _colourMeta = const VerificationMeta('colour');
  @override
  late final GeneratedColumn<int> colour = GeneratedColumn<int>(
    'colour',
    aliasedName,
    false,
    check: () => ComparableExpr(colour).isBetweenValues(0, 24),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta('sortOrder');
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [accountId, colour, icon, sortOrder];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'categories';
  @override
  VerificationContext validateIntegrity(Insertable<Category> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(_accountIdMeta, accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta));
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('colour')) {
      context.handle(_colourMeta, colour.isAcceptableOrUnknown(data['colour']!, _colourMeta));
    } else if (isInserting) {
      context.missing(_colourMeta);
    }
    if (data.containsKey('icon')) {
      context.handle(_iconMeta, icon.isAcceptableOrUnknown(data['icon']!, _iconMeta));
    } else if (isInserting) {
      context.missing(_iconMeta);
    }
    if (data.containsKey('sort_order')) {
      context.handle(_sortOrderMeta, sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta));
    } else if (isInserting) {
      context.missing(_sortOrderMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {colour},
    {icon},
  ];
  @override
  Category map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Category(
      accountId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}account_id'])!,
      colour: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}colour'])!,
      icon: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}icon'])!,
      sortOrder: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}sort_order'])!,
    );
  }

  @override
  $CategoriesTable createAlias(String alias) {
    return $CategoriesTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class Category extends DataClass implements Insertable<Category> {
  final String accountId;

  /// Index into the category palette (0 to 24).
  final int colour;

  /// Icon key, such as food or bus.
  final String icon;
  final int sortOrder;
  const Category({required this.accountId, required this.colour, required this.icon, required this.sortOrder});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['colour'] = Variable<int>(colour);
    map['icon'] = Variable<String>(icon);
    map['sort_order'] = Variable<int>(sortOrder);
    return map;
  }

  CategoriesCompanion toCompanion(bool nullToAbsent) {
    return CategoriesCompanion(
      accountId: Value(accountId),
      colour: Value(colour),
      icon: Value(icon),
      sortOrder: Value(sortOrder),
    );
  }

  factory Category.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Category(
      accountId: serializer.fromJson<String>(json['accountId']),
      colour: serializer.fromJson<int>(json['colour']),
      icon: serializer.fromJson<String>(json['icon']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'colour': serializer.toJson<int>(colour),
      'icon': serializer.toJson<String>(icon),
      'sortOrder': serializer.toJson<int>(sortOrder),
    };
  }

  Category copyWith({String? accountId, int? colour, String? icon, int? sortOrder}) => Category(
    accountId: accountId ?? this.accountId,
    colour: colour ?? this.colour,
    icon: icon ?? this.icon,
    sortOrder: sortOrder ?? this.sortOrder,
  );
  Category copyWithCompanion(CategoriesCompanion data) {
    return Category(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      colour: data.colour.present ? data.colour.value : this.colour,
      icon: data.icon.present ? data.icon.value : this.icon,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Category(')
          ..write('accountId: $accountId, ')
          ..write('colour: $colour, ')
          ..write('icon: $icon, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(accountId, colour, icon, sortOrder);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Category &&
          other.accountId == this.accountId &&
          other.colour == this.colour &&
          other.icon == this.icon &&
          other.sortOrder == this.sortOrder);
}

class CategoriesCompanion extends UpdateCompanion<Category> {
  final Value<String> accountId;
  final Value<int> colour;
  final Value<String> icon;
  final Value<int> sortOrder;
  final Value<int> rowid;
  const CategoriesCompanion({
    this.accountId = const Value.absent(),
    this.colour = const Value.absent(),
    this.icon = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CategoriesCompanion.insert({
    required String accountId,
    required int colour,
    required String icon,
    required int sortOrder,
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       colour = Value(colour),
       icon = Value(icon),
       sortOrder = Value(sortOrder);
  static Insertable<Category> custom({
    Expression<String>? accountId,
    Expression<int>? colour,
    Expression<String>? icon,
    Expression<int>? sortOrder,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (colour != null) 'colour': colour,
      if (icon != null) 'icon': icon,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CategoriesCompanion copyWith({
    Value<String>? accountId,
    Value<int>? colour,
    Value<String>? icon,
    Value<int>? sortOrder,
    Value<int>? rowid,
  }) {
    return CategoriesCompanion(
      accountId: accountId ?? this.accountId,
      colour: colour ?? this.colour,
      icon: icon ?? this.icon,
      sortOrder: sortOrder ?? this.sortOrder,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (colour.present) {
      map['colour'] = Variable<int>(colour.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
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
    return (StringBuffer('CategoriesCompanion(')
          ..write('accountId: $accountId, ')
          ..write('colour: $colour, ')
          ..write('icon: $icon, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LedgerTransactionsTable extends LedgerTransactions with TableInfo<$LedgerTransactionsTable, LedgerTransaction> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LedgerTransactionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    check: () => kind.isIn(const [
      'expense',
      'refund',
      'income',
      'transfer',
      'card_payment',
      'loan',
      'repayment',
      'write_off',
      'adjustment',
      'opening_balance',
      'borrow',
      'pay_back',
    ]),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _paymentMethodMeta = const VerificationMeta('paymentMethod');
  @override
  late final GeneratedColumn<String> paymentMethod = GeneratedColumn<String>(
    'payment_method',
    aliasedName,
    true,
    check: () => paymentMethod.isIn(const ['upi', 'credit_card', 'cash', 'debit_card', 'net_banking', 'auto_debit']),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _channelMeta = const VerificationMeta('channel');
  @override
  late final GeneratedColumn<String> channel = GeneratedColumn<String>(
    'channel',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _occurredAtMeta = const VerificationMeta('occurredAt');
  @override
  late final GeneratedColumn<int> occurredAt = GeneratedColumn<int>(
    'occurred_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _localDateMeta = const VerificationMeta('localDate');
  @override
  late final GeneratedColumn<String> localDate = GeneratedColumn<String>(
    'local_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _merchantMeta = const VerificationMeta('merchant');
  @override
  late final GeneratedColumn<String> merchant = GeneratedColumn<String>(
    'merchant',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _refundOfMeta = const VerificationMeta('refundOf');
  @override
  late final GeneratedColumn<String> refundOf = GeneratedColumn<String>(
    'refund_of',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES ledger_transactions (id)'),
  );
  static const VerificationMeta _splitOfMeta = const VerificationMeta('splitOf');
  @override
  late final GeneratedColumn<String> splitOf = GeneratedColumn<String>(
    'split_of',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES ledger_transactions (id)'),
  );
  static const VerificationMeta _notMineMeta = const VerificationMeta('notMine');
  @override
  late final GeneratedColumn<bool> notMine = GeneratedColumn<bool>(
    'not_mine',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("not_mine" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta('revision');
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    kind,
    paymentMethod,
    channel,
    occurredAt,
    localDate,
    merchant,
    note,
    refundOf,
    splitOf,
    notMine,
    revision,
    createdAt,
    updatedAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'ledger_transactions';
  @override
  VerificationContext validateIntegrity(Insertable<LedgerTransaction> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(_kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('payment_method')) {
      context.handle(
        _paymentMethodMeta,
        paymentMethod.isAcceptableOrUnknown(data['payment_method']!, _paymentMethodMeta),
      );
    }
    if (data.containsKey('channel')) {
      context.handle(_channelMeta, channel.isAcceptableOrUnknown(data['channel']!, _channelMeta));
    }
    if (data.containsKey('occurred_at')) {
      context.handle(_occurredAtMeta, occurredAt.isAcceptableOrUnknown(data['occurred_at']!, _occurredAtMeta));
    } else if (isInserting) {
      context.missing(_occurredAtMeta);
    }
    if (data.containsKey('local_date')) {
      context.handle(_localDateMeta, localDate.isAcceptableOrUnknown(data['local_date']!, _localDateMeta));
    } else if (isInserting) {
      context.missing(_localDateMeta);
    }
    if (data.containsKey('merchant')) {
      context.handle(_merchantMeta, merchant.isAcceptableOrUnknown(data['merchant']!, _merchantMeta));
    }
    if (data.containsKey('note')) {
      context.handle(_noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    if (data.containsKey('refund_of')) {
      context.handle(_refundOfMeta, refundOf.isAcceptableOrUnknown(data['refund_of']!, _refundOfMeta));
    }
    if (data.containsKey('split_of')) {
      context.handle(_splitOfMeta, splitOf.isAcceptableOrUnknown(data['split_of']!, _splitOfMeta));
    }
    if (data.containsKey('not_mine')) {
      context.handle(_notMineMeta, notMine.isAcceptableOrUnknown(data['not_mine']!, _notMineMeta));
    }
    if (data.containsKey('revision')) {
      context.handle(_revisionMeta, revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta));
    } else if (isInserting) {
      context.missing(_revisionMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta, updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta, deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LedgerTransaction map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LedgerTransaction(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      kind: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      paymentMethod: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}payment_method']),
      channel: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}channel']),
      occurredAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}occurred_at'])!,
      localDate: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}local_date'])!,
      merchant: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}merchant']),
      note: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}note']),
      refundOf: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}refund_of']),
      splitOf: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}split_of']),
      notMine: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}not_mine'])!,
      revision: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}revision'])!,
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      deletedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
    );
  }

  @override
  $LedgerTransactionsTable createAlias(String alias) {
    return $LedgerTransactionsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class LedgerTransaction extends DataClass implements Insertable<LedgerTransaction> {
  final String id;
  final String kind;

  /// Required for expenses, refunds, loans and repayments; empty otherwise.
  final String? paymentMethod;

  /// How the SMS says it happened, such as upi_qr for a card paid by UPI QR.
  final String? channel;
  final int occurredAt;

  /// The local calendar day, YYYY-MM-DD, for totals by day.
  final String localDate;

  /// The shop or person. For a loan: what it was for.
  final String? merchant;
  final String? note;
  final String? refundOf;

  /// For a loan: the expense whose bill it is a friend's share of (Phase 11,
  /// part 4). The expense is the owner's share; it and its loans are one
  /// split, paid from the same account.
  final String? splitOf;

  /// An expense paid for someone else, such as family (owner, 29 Dec 2026):
  /// it counts in its card's bill and in no spending total.
  final bool notMine;
  final int revision;
  final int createdAt;
  final int updatedAt;
  final int? deletedAt;
  const LedgerTransaction({
    required this.id,
    required this.kind,
    this.paymentMethod,
    this.channel,
    required this.occurredAt,
    required this.localDate,
    this.merchant,
    this.note,
    this.refundOf,
    this.splitOf,
    required this.notMine,
    required this.revision,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['kind'] = Variable<String>(kind);
    if (!nullToAbsent || paymentMethod != null) {
      map['payment_method'] = Variable<String>(paymentMethod);
    }
    if (!nullToAbsent || channel != null) {
      map['channel'] = Variable<String>(channel);
    }
    map['occurred_at'] = Variable<int>(occurredAt);
    map['local_date'] = Variable<String>(localDate);
    if (!nullToAbsent || merchant != null) {
      map['merchant'] = Variable<String>(merchant);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    if (!nullToAbsent || refundOf != null) {
      map['refund_of'] = Variable<String>(refundOf);
    }
    if (!nullToAbsent || splitOf != null) {
      map['split_of'] = Variable<String>(splitOf);
    }
    map['not_mine'] = Variable<bool>(notMine);
    map['revision'] = Variable<int>(revision);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    return map;
  }

  LedgerTransactionsCompanion toCompanion(bool nullToAbsent) {
    return LedgerTransactionsCompanion(
      id: Value(id),
      kind: Value(kind),
      paymentMethod: paymentMethod == null && nullToAbsent ? const Value.absent() : Value(paymentMethod),
      channel: channel == null && nullToAbsent ? const Value.absent() : Value(channel),
      occurredAt: Value(occurredAt),
      localDate: Value(localDate),
      merchant: merchant == null && nullToAbsent ? const Value.absent() : Value(merchant),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      refundOf: refundOf == null && nullToAbsent ? const Value.absent() : Value(refundOf),
      splitOf: splitOf == null && nullToAbsent ? const Value.absent() : Value(splitOf),
      notMine: Value(notMine),
      revision: Value(revision),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent ? const Value.absent() : Value(deletedAt),
    );
  }

  factory LedgerTransaction.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LedgerTransaction(
      id: serializer.fromJson<String>(json['id']),
      kind: serializer.fromJson<String>(json['kind']),
      paymentMethod: serializer.fromJson<String?>(json['paymentMethod']),
      channel: serializer.fromJson<String?>(json['channel']),
      occurredAt: serializer.fromJson<int>(json['occurredAt']),
      localDate: serializer.fromJson<String>(json['localDate']),
      merchant: serializer.fromJson<String?>(json['merchant']),
      note: serializer.fromJson<String?>(json['note']),
      refundOf: serializer.fromJson<String?>(json['refundOf']),
      splitOf: serializer.fromJson<String?>(json['splitOf']),
      notMine: serializer.fromJson<bool>(json['notMine']),
      revision: serializer.fromJson<int>(json['revision']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'kind': serializer.toJson<String>(kind),
      'paymentMethod': serializer.toJson<String?>(paymentMethod),
      'channel': serializer.toJson<String?>(channel),
      'occurredAt': serializer.toJson<int>(occurredAt),
      'localDate': serializer.toJson<String>(localDate),
      'merchant': serializer.toJson<String?>(merchant),
      'note': serializer.toJson<String?>(note),
      'refundOf': serializer.toJson<String?>(refundOf),
      'splitOf': serializer.toJson<String?>(splitOf),
      'notMine': serializer.toJson<bool>(notMine),
      'revision': serializer.toJson<int>(revision),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'deletedAt': serializer.toJson<int?>(deletedAt),
    };
  }

  LedgerTransaction copyWith({
    String? id,
    String? kind,
    Value<String?> paymentMethod = const Value.absent(),
    Value<String?> channel = const Value.absent(),
    int? occurredAt,
    String? localDate,
    Value<String?> merchant = const Value.absent(),
    Value<String?> note = const Value.absent(),
    Value<String?> refundOf = const Value.absent(),
    Value<String?> splitOf = const Value.absent(),
    bool? notMine,
    int? revision,
    int? createdAt,
    int? updatedAt,
    Value<int?> deletedAt = const Value.absent(),
  }) => LedgerTransaction(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    paymentMethod: paymentMethod.present ? paymentMethod.value : this.paymentMethod,
    channel: channel.present ? channel.value : this.channel,
    occurredAt: occurredAt ?? this.occurredAt,
    localDate: localDate ?? this.localDate,
    merchant: merchant.present ? merchant.value : this.merchant,
    note: note.present ? note.value : this.note,
    refundOf: refundOf.present ? refundOf.value : this.refundOf,
    splitOf: splitOf.present ? splitOf.value : this.splitOf,
    notMine: notMine ?? this.notMine,
    revision: revision ?? this.revision,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  LedgerTransaction copyWithCompanion(LedgerTransactionsCompanion data) {
    return LedgerTransaction(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      paymentMethod: data.paymentMethod.present ? data.paymentMethod.value : this.paymentMethod,
      channel: data.channel.present ? data.channel.value : this.channel,
      occurredAt: data.occurredAt.present ? data.occurredAt.value : this.occurredAt,
      localDate: data.localDate.present ? data.localDate.value : this.localDate,
      merchant: data.merchant.present ? data.merchant.value : this.merchant,
      note: data.note.present ? data.note.value : this.note,
      refundOf: data.refundOf.present ? data.refundOf.value : this.refundOf,
      splitOf: data.splitOf.present ? data.splitOf.value : this.splitOf,
      notMine: data.notMine.present ? data.notMine.value : this.notMine,
      revision: data.revision.present ? data.revision.value : this.revision,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LedgerTransaction(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('paymentMethod: $paymentMethod, ')
          ..write('channel: $channel, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('localDate: $localDate, ')
          ..write('merchant: $merchant, ')
          ..write('note: $note, ')
          ..write('refundOf: $refundOf, ')
          ..write('splitOf: $splitOf, ')
          ..write('notMine: $notMine, ')
          ..write('revision: $revision, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    kind,
    paymentMethod,
    channel,
    occurredAt,
    localDate,
    merchant,
    note,
    refundOf,
    splitOf,
    notMine,
    revision,
    createdAt,
    updatedAt,
    deletedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LedgerTransaction &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.paymentMethod == this.paymentMethod &&
          other.channel == this.channel &&
          other.occurredAt == this.occurredAt &&
          other.localDate == this.localDate &&
          other.merchant == this.merchant &&
          other.note == this.note &&
          other.refundOf == this.refundOf &&
          other.splitOf == this.splitOf &&
          other.notMine == this.notMine &&
          other.revision == this.revision &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class LedgerTransactionsCompanion extends UpdateCompanion<LedgerTransaction> {
  final Value<String> id;
  final Value<String> kind;
  final Value<String?> paymentMethod;
  final Value<String?> channel;
  final Value<int> occurredAt;
  final Value<String> localDate;
  final Value<String?> merchant;
  final Value<String?> note;
  final Value<String?> refundOf;
  final Value<String?> splitOf;
  final Value<bool> notMine;
  final Value<int> revision;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int?> deletedAt;
  final Value<int> rowid;
  const LedgerTransactionsCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.paymentMethod = const Value.absent(),
    this.channel = const Value.absent(),
    this.occurredAt = const Value.absent(),
    this.localDate = const Value.absent(),
    this.merchant = const Value.absent(),
    this.note = const Value.absent(),
    this.refundOf = const Value.absent(),
    this.splitOf = const Value.absent(),
    this.notMine = const Value.absent(),
    this.revision = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LedgerTransactionsCompanion.insert({
    required String id,
    required String kind,
    this.paymentMethod = const Value.absent(),
    this.channel = const Value.absent(),
    required int occurredAt,
    required String localDate,
    this.merchant = const Value.absent(),
    this.note = const Value.absent(),
    this.refundOf = const Value.absent(),
    this.splitOf = const Value.absent(),
    this.notMine = const Value.absent(),
    required int revision,
    required int createdAt,
    required int updatedAt,
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       kind = Value(kind),
       occurredAt = Value(occurredAt),
       localDate = Value(localDate),
       revision = Value(revision),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<LedgerTransaction> custom({
    Expression<String>? id,
    Expression<String>? kind,
    Expression<String>? paymentMethod,
    Expression<String>? channel,
    Expression<int>? occurredAt,
    Expression<String>? localDate,
    Expression<String>? merchant,
    Expression<String>? note,
    Expression<String>? refundOf,
    Expression<String>? splitOf,
    Expression<bool>? notMine,
    Expression<int>? revision,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (paymentMethod != null) 'payment_method': paymentMethod,
      if (channel != null) 'channel': channel,
      if (occurredAt != null) 'occurred_at': occurredAt,
      if (localDate != null) 'local_date': localDate,
      if (merchant != null) 'merchant': merchant,
      if (note != null) 'note': note,
      if (refundOf != null) 'refund_of': refundOf,
      if (splitOf != null) 'split_of': splitOf,
      if (notMine != null) 'not_mine': notMine,
      if (revision != null) 'revision': revision,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LedgerTransactionsCompanion copyWith({
    Value<String>? id,
    Value<String>? kind,
    Value<String?>? paymentMethod,
    Value<String?>? channel,
    Value<int>? occurredAt,
    Value<String>? localDate,
    Value<String?>? merchant,
    Value<String?>? note,
    Value<String?>? refundOf,
    Value<String?>? splitOf,
    Value<bool>? notMine,
    Value<int>? revision,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int?>? deletedAt,
    Value<int>? rowid,
  }) {
    return LedgerTransactionsCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      channel: channel ?? this.channel,
      occurredAt: occurredAt ?? this.occurredAt,
      localDate: localDate ?? this.localDate,
      merchant: merchant ?? this.merchant,
      note: note ?? this.note,
      refundOf: refundOf ?? this.refundOf,
      splitOf: splitOf ?? this.splitOf,
      notMine: notMine ?? this.notMine,
      revision: revision ?? this.revision,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (paymentMethod.present) {
      map['payment_method'] = Variable<String>(paymentMethod.value);
    }
    if (channel.present) {
      map['channel'] = Variable<String>(channel.value);
    }
    if (occurredAt.present) {
      map['occurred_at'] = Variable<int>(occurredAt.value);
    }
    if (localDate.present) {
      map['local_date'] = Variable<String>(localDate.value);
    }
    if (merchant.present) {
      map['merchant'] = Variable<String>(merchant.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (refundOf.present) {
      map['refund_of'] = Variable<String>(refundOf.value);
    }
    if (splitOf.present) {
      map['split_of'] = Variable<String>(splitOf.value);
    }
    if (notMine.present) {
      map['not_mine'] = Variable<bool>(notMine.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LedgerTransactionsCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('paymentMethod: $paymentMethod, ')
          ..write('channel: $channel, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('localDate: $localDate, ')
          ..write('merchant: $merchant, ')
          ..write('note: $note, ')
          ..write('refundOf: $refundOf, ')
          ..write('splitOf: $splitOf, ')
          ..write('notMine: $notMine, ')
          ..write('revision: $revision, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PeopleTable extends People with TableInfo<$PeopleTable, Person> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PeopleTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'people';
  @override
  VerificationContext validateIntegrity(Insertable<Person> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Person map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Person(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $PeopleTable createAlias(String alias) {
    return $PeopleTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class Person extends DataClass implements Insertable<Person> {
  final String id;
  final String name;
  final int createdAt;
  const Person({required this.id, required this.name, required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  PeopleCompanion toCompanion(bool nullToAbsent) {
    return PeopleCompanion(id: Value(id), name: Value(name), createdAt: Value(createdAt));
  }

  factory Person.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Person(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  Person copyWith({String? id, String? name, int? createdAt}) =>
      Person(id: id ?? this.id, name: name ?? this.name, createdAt: createdAt ?? this.createdAt);
  Person copyWithCompanion(PeopleCompanion data) {
    return Person(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Person(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Person && other.id == this.id && other.name == this.name && other.createdAt == this.createdAt);
}

class PeopleCompanion extends UpdateCompanion<Person> {
  final Value<String> id;
  final Value<String> name;
  final Value<int> createdAt;
  final Value<int> rowid;
  const PeopleCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PeopleCompanion.insert({
    required String id,
    required String name,
    required int createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       createdAt = Value(createdAt);
  static Insertable<Person> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PeopleCompanion copyWith({Value<String>? id, Value<String>? name, Value<int>? createdAt, Value<int>? rowid}) {
    return PeopleCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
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
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PeopleCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LoansTable extends Loans with TableInfo<$LoansTable, Loan> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LoansTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta('accountId');
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES accounts (id)'),
  );
  static const VerificationMeta _personIdMeta = const VerificationMeta('personId');
  @override
  late final GeneratedColumn<String> personId = GeneratedColumn<String>(
    'person_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES people (id)'),
  );
  @override
  List<GeneratedColumn> get $columns => [accountId, personId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'loans';
  @override
  VerificationContext validateIntegrity(Insertable<Loan> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(_accountIdMeta, accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta));
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('person_id')) {
      context.handle(_personIdMeta, personId.isAcceptableOrUnknown(data['person_id']!, _personIdMeta));
    } else if (isInserting) {
      context.missing(_personIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId};
  @override
  Loan map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Loan(
      accountId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}account_id'])!,
      personId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}person_id'])!,
    );
  }

  @override
  $LoansTable createAlias(String alias) {
    return $LoansTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class Loan extends DataClass implements Insertable<Loan> {
  final String accountId;
  final String personId;
  const Loan({required this.accountId, required this.personId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['person_id'] = Variable<String>(personId);
    return map;
  }

  LoansCompanion toCompanion(bool nullToAbsent) {
    return LoansCompanion(accountId: Value(accountId), personId: Value(personId));
  }

  factory Loan.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Loan(
      accountId: serializer.fromJson<String>(json['accountId']),
      personId: serializer.fromJson<String>(json['personId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'personId': serializer.toJson<String>(personId),
    };
  }

  Loan copyWith({String? accountId, String? personId}) =>
      Loan(accountId: accountId ?? this.accountId, personId: personId ?? this.personId);
  Loan copyWithCompanion(LoansCompanion data) {
    return Loan(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      personId: data.personId.present ? data.personId.value : this.personId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Loan(')
          ..write('accountId: $accountId, ')
          ..write('personId: $personId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(accountId, personId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Loan && other.accountId == this.accountId && other.personId == this.personId);
}

class LoansCompanion extends UpdateCompanion<Loan> {
  final Value<String> accountId;
  final Value<String> personId;
  final Value<int> rowid;
  const LoansCompanion({
    this.accountId = const Value.absent(),
    this.personId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LoansCompanion.insert({required String accountId, required String personId, this.rowid = const Value.absent()})
    : accountId = Value(accountId),
      personId = Value(personId);
  static Insertable<Loan> custom({
    Expression<String>? accountId,
    Expression<String>? personId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (personId != null) 'person_id': personId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LoansCompanion copyWith({Value<String>? accountId, Value<String>? personId, Value<int>? rowid}) {
    return LoansCompanion(
      accountId: accountId ?? this.accountId,
      personId: personId ?? this.personId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (personId.present) {
      map['person_id'] = Variable<String>(personId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LoansCompanion(')
          ..write('accountId: $accountId, ')
          ..write('personId: $personId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PostingsTable extends Postings with TableInfo<$PostingsTable, Posting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PostingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _transactionIdMeta = const VerificationMeta('transactionId');
  @override
  late final GeneratedColumn<String> transactionId = GeneratedColumn<String>(
    'transaction_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES ledger_transactions (id)'),
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta('accountId');
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES accounts (id)'),
  );
  static const VerificationMeta _amountPaiseMeta = const VerificationMeta('amountPaise');
  @override
  late final GeneratedColumn<int> amountPaise = GeneratedColumn<int>(
    'amount_paise',
    aliasedName,
    false,
    check: () => BooleanExpressionOperators(amountPaise.equals(0)).not(),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, transactionId, accountId, amountPaise];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'postings';
  @override
  VerificationContext validateIntegrity(Insertable<Posting> instance, {bool isInserting = false}) {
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
        transactionId.isAcceptableOrUnknown(data['transaction_id']!, _transactionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_transactionIdMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(_accountIdMeta, accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta));
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('amount_paise')) {
      context.handle(_amountPaiseMeta, amountPaise.isAcceptableOrUnknown(data['amount_paise']!, _amountPaiseMeta));
    } else if (isInserting) {
      context.missing(_amountPaiseMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {transactionId, accountId},
  ];
  @override
  Posting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Posting(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      transactionId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}transaction_id'])!,
      accountId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}account_id'])!,
      amountPaise: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}amount_paise'])!,
    );
  }

  @override
  $PostingsTable createAlias(String alias) {
    return $PostingsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class Posting extends DataClass implements Insertable<Posting> {
  final String id;
  final String transactionId;
  final String accountId;
  final int amountPaise;
  const Posting({required this.id, required this.transactionId, required this.accountId, required this.amountPaise});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['transaction_id'] = Variable<String>(transactionId);
    map['account_id'] = Variable<String>(accountId);
    map['amount_paise'] = Variable<int>(amountPaise);
    return map;
  }

  PostingsCompanion toCompanion(bool nullToAbsent) {
    return PostingsCompanion(
      id: Value(id),
      transactionId: Value(transactionId),
      accountId: Value(accountId),
      amountPaise: Value(amountPaise),
    );
  }

  factory Posting.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Posting(
      id: serializer.fromJson<String>(json['id']),
      transactionId: serializer.fromJson<String>(json['transactionId']),
      accountId: serializer.fromJson<String>(json['accountId']),
      amountPaise: serializer.fromJson<int>(json['amountPaise']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'transactionId': serializer.toJson<String>(transactionId),
      'accountId': serializer.toJson<String>(accountId),
      'amountPaise': serializer.toJson<int>(amountPaise),
    };
  }

  Posting copyWith({String? id, String? transactionId, String? accountId, int? amountPaise}) => Posting(
    id: id ?? this.id,
    transactionId: transactionId ?? this.transactionId,
    accountId: accountId ?? this.accountId,
    amountPaise: amountPaise ?? this.amountPaise,
  );
  Posting copyWithCompanion(PostingsCompanion data) {
    return Posting(
      id: data.id.present ? data.id.value : this.id,
      transactionId: data.transactionId.present ? data.transactionId.value : this.transactionId,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      amountPaise: data.amountPaise.present ? data.amountPaise.value : this.amountPaise,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Posting(')
          ..write('id: $id, ')
          ..write('transactionId: $transactionId, ')
          ..write('accountId: $accountId, ')
          ..write('amountPaise: $amountPaise')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, transactionId, accountId, amountPaise);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Posting &&
          other.id == this.id &&
          other.transactionId == this.transactionId &&
          other.accountId == this.accountId &&
          other.amountPaise == this.amountPaise);
}

class PostingsCompanion extends UpdateCompanion<Posting> {
  final Value<String> id;
  final Value<String> transactionId;
  final Value<String> accountId;
  final Value<int> amountPaise;
  final Value<int> rowid;
  const PostingsCompanion({
    this.id = const Value.absent(),
    this.transactionId = const Value.absent(),
    this.accountId = const Value.absent(),
    this.amountPaise = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PostingsCompanion.insert({
    required String id,
    required String transactionId,
    required String accountId,
    required int amountPaise,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       transactionId = Value(transactionId),
       accountId = Value(accountId),
       amountPaise = Value(amountPaise);
  static Insertable<Posting> custom({
    Expression<String>? id,
    Expression<String>? transactionId,
    Expression<String>? accountId,
    Expression<int>? amountPaise,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (transactionId != null) 'transaction_id': transactionId,
      if (accountId != null) 'account_id': accountId,
      if (amountPaise != null) 'amount_paise': amountPaise,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PostingsCompanion copyWith({
    Value<String>? id,
    Value<String>? transactionId,
    Value<String>? accountId,
    Value<int>? amountPaise,
    Value<int>? rowid,
  }) {
    return PostingsCompanion(
      id: id ?? this.id,
      transactionId: transactionId ?? this.transactionId,
      accountId: accountId ?? this.accountId,
      amountPaise: amountPaise ?? this.amountPaise,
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
    if (amountPaise.present) {
      map['amount_paise'] = Variable<int>(amountPaise.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PostingsCompanion(')
          ..write('id: $id, ')
          ..write('transactionId: $transactionId, ')
          ..write('accountId: $accountId, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TransactionRevisionsTable extends TransactionRevisions
    with TableInfo<$TransactionRevisionsTable, TransactionRevision> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransactionRevisionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _transactionIdMeta = const VerificationMeta('transactionId');
  @override
  late final GeneratedColumn<String> transactionId = GeneratedColumn<String>(
    'transaction_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES ledger_transactions (id)'),
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta('revision');
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actionMeta = const VerificationMeta('action');
  @override
  late final GeneratedColumn<String> action = GeneratedColumn<String>(
    'action',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _snapshotJsonMeta = const VerificationMeta('snapshotJson');
  @override
  late final GeneratedColumn<String> snapshotJson = GeneratedColumn<String>(
    'snapshot_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  @override
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _operationIdMeta = const VerificationMeta('operationId');
  @override
  late final GeneratedColumn<String> operationId = GeneratedColumn<String>(
    'operation_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _changedAtMeta = const VerificationMeta('changedAt');
  @override
  late final GeneratedColumn<int> changedAt = GeneratedColumn<int>(
    'changed_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    transactionId,
    revision,
    action,
    snapshotJson,
    reason,
    operationId,
    changedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transaction_revisions';
  @override
  VerificationContext validateIntegrity(Insertable<TransactionRevision> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('transaction_id')) {
      context.handle(
        _transactionIdMeta,
        transactionId.isAcceptableOrUnknown(data['transaction_id']!, _transactionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_transactionIdMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(_revisionMeta, revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta));
    } else if (isInserting) {
      context.missing(_revisionMeta);
    }
    if (data.containsKey('action')) {
      context.handle(_actionMeta, action.isAcceptableOrUnknown(data['action']!, _actionMeta));
    } else if (isInserting) {
      context.missing(_actionMeta);
    }
    if (data.containsKey('snapshot_json')) {
      context.handle(_snapshotJsonMeta, snapshotJson.isAcceptableOrUnknown(data['snapshot_json']!, _snapshotJsonMeta));
    } else if (isInserting) {
      context.missing(_snapshotJsonMeta);
    }
    if (data.containsKey('reason')) {
      context.handle(_reasonMeta, reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta));
    }
    if (data.containsKey('operation_id')) {
      context.handle(_operationIdMeta, operationId.isAcceptableOrUnknown(data['operation_id']!, _operationIdMeta));
    }
    if (data.containsKey('changed_at')) {
      context.handle(_changedAtMeta, changedAt.isAcceptableOrUnknown(data['changed_at']!, _changedAtMeta));
    } else if (isInserting) {
      context.missing(_changedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {transactionId, revision},
  ];
  @override
  TransactionRevision map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TransactionRevision(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      transactionId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}transaction_id'])!,
      revision: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}revision'])!,
      action: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}action'])!,
      snapshotJson: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}snapshot_json'])!,
      reason: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}reason']),
      operationId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}operation_id']),
      changedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}changed_at'])!,
    );
  }

  @override
  $TransactionRevisionsTable createAlias(String alias) {
    return $TransactionRevisionsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class TransactionRevision extends DataClass implements Insertable<TransactionRevision> {
  final int id;
  final String transactionId;
  final int revision;

  /// create, edit, delete or undo.
  final String action;
  final String snapshotJson;
  final String? reason;

  /// Groups the revisions written by one user action.
  final String? operationId;
  final int changedAt;
  const TransactionRevision({
    required this.id,
    required this.transactionId,
    required this.revision,
    required this.action,
    required this.snapshotJson,
    this.reason,
    this.operationId,
    required this.changedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['transaction_id'] = Variable<String>(transactionId);
    map['revision'] = Variable<int>(revision);
    map['action'] = Variable<String>(action);
    map['snapshot_json'] = Variable<String>(snapshotJson);
    if (!nullToAbsent || reason != null) {
      map['reason'] = Variable<String>(reason);
    }
    if (!nullToAbsent || operationId != null) {
      map['operation_id'] = Variable<String>(operationId);
    }
    map['changed_at'] = Variable<int>(changedAt);
    return map;
  }

  TransactionRevisionsCompanion toCompanion(bool nullToAbsent) {
    return TransactionRevisionsCompanion(
      id: Value(id),
      transactionId: Value(transactionId),
      revision: Value(revision),
      action: Value(action),
      snapshotJson: Value(snapshotJson),
      reason: reason == null && nullToAbsent ? const Value.absent() : Value(reason),
      operationId: operationId == null && nullToAbsent ? const Value.absent() : Value(operationId),
      changedAt: Value(changedAt),
    );
  }

  factory TransactionRevision.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TransactionRevision(
      id: serializer.fromJson<int>(json['id']),
      transactionId: serializer.fromJson<String>(json['transactionId']),
      revision: serializer.fromJson<int>(json['revision']),
      action: serializer.fromJson<String>(json['action']),
      snapshotJson: serializer.fromJson<String>(json['snapshotJson']),
      reason: serializer.fromJson<String?>(json['reason']),
      operationId: serializer.fromJson<String?>(json['operationId']),
      changedAt: serializer.fromJson<int>(json['changedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'transactionId': serializer.toJson<String>(transactionId),
      'revision': serializer.toJson<int>(revision),
      'action': serializer.toJson<String>(action),
      'snapshotJson': serializer.toJson<String>(snapshotJson),
      'reason': serializer.toJson<String?>(reason),
      'operationId': serializer.toJson<String?>(operationId),
      'changedAt': serializer.toJson<int>(changedAt),
    };
  }

  TransactionRevision copyWith({
    int? id,
    String? transactionId,
    int? revision,
    String? action,
    String? snapshotJson,
    Value<String?> reason = const Value.absent(),
    Value<String?> operationId = const Value.absent(),
    int? changedAt,
  }) => TransactionRevision(
    id: id ?? this.id,
    transactionId: transactionId ?? this.transactionId,
    revision: revision ?? this.revision,
    action: action ?? this.action,
    snapshotJson: snapshotJson ?? this.snapshotJson,
    reason: reason.present ? reason.value : this.reason,
    operationId: operationId.present ? operationId.value : this.operationId,
    changedAt: changedAt ?? this.changedAt,
  );
  TransactionRevision copyWithCompanion(TransactionRevisionsCompanion data) {
    return TransactionRevision(
      id: data.id.present ? data.id.value : this.id,
      transactionId: data.transactionId.present ? data.transactionId.value : this.transactionId,
      revision: data.revision.present ? data.revision.value : this.revision,
      action: data.action.present ? data.action.value : this.action,
      snapshotJson: data.snapshotJson.present ? data.snapshotJson.value : this.snapshotJson,
      reason: data.reason.present ? data.reason.value : this.reason,
      operationId: data.operationId.present ? data.operationId.value : this.operationId,
      changedAt: data.changedAt.present ? data.changedAt.value : this.changedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TransactionRevision(')
          ..write('id: $id, ')
          ..write('transactionId: $transactionId, ')
          ..write('revision: $revision, ')
          ..write('action: $action, ')
          ..write('snapshotJson: $snapshotJson, ')
          ..write('reason: $reason, ')
          ..write('operationId: $operationId, ')
          ..write('changedAt: $changedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, transactionId, revision, action, snapshotJson, reason, operationId, changedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TransactionRevision &&
          other.id == this.id &&
          other.transactionId == this.transactionId &&
          other.revision == this.revision &&
          other.action == this.action &&
          other.snapshotJson == this.snapshotJson &&
          other.reason == this.reason &&
          other.operationId == this.operationId &&
          other.changedAt == this.changedAt);
}

class TransactionRevisionsCompanion extends UpdateCompanion<TransactionRevision> {
  final Value<int> id;
  final Value<String> transactionId;
  final Value<int> revision;
  final Value<String> action;
  final Value<String> snapshotJson;
  final Value<String?> reason;
  final Value<String?> operationId;
  final Value<int> changedAt;
  const TransactionRevisionsCompanion({
    this.id = const Value.absent(),
    this.transactionId = const Value.absent(),
    this.revision = const Value.absent(),
    this.action = const Value.absent(),
    this.snapshotJson = const Value.absent(),
    this.reason = const Value.absent(),
    this.operationId = const Value.absent(),
    this.changedAt = const Value.absent(),
  });
  TransactionRevisionsCompanion.insert({
    this.id = const Value.absent(),
    required String transactionId,
    required int revision,
    required String action,
    required String snapshotJson,
    this.reason = const Value.absent(),
    this.operationId = const Value.absent(),
    required int changedAt,
  }) : transactionId = Value(transactionId),
       revision = Value(revision),
       action = Value(action),
       snapshotJson = Value(snapshotJson),
       changedAt = Value(changedAt);
  static Insertable<TransactionRevision> custom({
    Expression<int>? id,
    Expression<String>? transactionId,
    Expression<int>? revision,
    Expression<String>? action,
    Expression<String>? snapshotJson,
    Expression<String>? reason,
    Expression<String>? operationId,
    Expression<int>? changedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (transactionId != null) 'transaction_id': transactionId,
      if (revision != null) 'revision': revision,
      if (action != null) 'action': action,
      if (snapshotJson != null) 'snapshot_json': snapshotJson,
      if (reason != null) 'reason': reason,
      if (operationId != null) 'operation_id': operationId,
      if (changedAt != null) 'changed_at': changedAt,
    });
  }

  TransactionRevisionsCompanion copyWith({
    Value<int>? id,
    Value<String>? transactionId,
    Value<int>? revision,
    Value<String>? action,
    Value<String>? snapshotJson,
    Value<String?>? reason,
    Value<String?>? operationId,
    Value<int>? changedAt,
  }) {
    return TransactionRevisionsCompanion(
      id: id ?? this.id,
      transactionId: transactionId ?? this.transactionId,
      revision: revision ?? this.revision,
      action: action ?? this.action,
      snapshotJson: snapshotJson ?? this.snapshotJson,
      reason: reason ?? this.reason,
      operationId: operationId ?? this.operationId,
      changedAt: changedAt ?? this.changedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (transactionId.present) {
      map['transaction_id'] = Variable<String>(transactionId.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (action.present) {
      map['action'] = Variable<String>(action.value);
    }
    if (snapshotJson.present) {
      map['snapshot_json'] = Variable<String>(snapshotJson.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (operationId.present) {
      map['operation_id'] = Variable<String>(operationId.value);
    }
    if (changedAt.present) {
      map['changed_at'] = Variable<int>(changedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransactionRevisionsCompanion(')
          ..write('id: $id, ')
          ..write('transactionId: $transactionId, ')
          ..write('revision: $revision, ')
          ..write('action: $action, ')
          ..write('snapshotJson: $snapshotJson, ')
          ..write('reason: $reason, ')
          ..write('operationId: $operationId, ')
          ..write('changedAt: $changedAt')
          ..write(')'))
        .toString();
  }
}

class $BalanceCheckpointsTable extends BalanceCheckpoints with TableInfo<$BalanceCheckpointsTable, BalanceCheckpoint> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BalanceCheckpointsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta('accountId');
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES accounts (id)'),
  );
  static const VerificationMeta _asOfMeta = const VerificationMeta('asOf');
  @override
  late final GeneratedColumn<int> asOf = GeneratedColumn<int>(
    'as_of',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actualPaiseMeta = const VerificationMeta('actualPaise');
  @override
  late final GeneratedColumn<int> actualPaise = GeneratedColumn<int>(
    'actual_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _needsRecheckMeta = const VerificationMeta('needsRecheck');
  @override
  late final GeneratedColumn<bool> needsRecheck = GeneratedColumn<bool>(
    'needs_recheck',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("needs_recheck" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    accountId,
    asOf,
    actualPaise,
    source,
    note,
    needsRecheck,
    createdAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'balance_checkpoints';
  @override
  VerificationContext validateIntegrity(Insertable<BalanceCheckpoint> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(_accountIdMeta, accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta));
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('as_of')) {
      context.handle(_asOfMeta, asOf.isAcceptableOrUnknown(data['as_of']!, _asOfMeta));
    } else if (isInserting) {
      context.missing(_asOfMeta);
    }
    if (data.containsKey('actual_paise')) {
      context.handle(_actualPaiseMeta, actualPaise.isAcceptableOrUnknown(data['actual_paise']!, _actualPaiseMeta));
    } else if (isInserting) {
      context.missing(_actualPaiseMeta);
    }
    if (data.containsKey('source')) {
      context.handle(_sourceMeta, source.isAcceptableOrUnknown(data['source']!, _sourceMeta));
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('note')) {
      context.handle(_noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    if (data.containsKey('needs_recheck')) {
      context.handle(_needsRecheckMeta, needsRecheck.isAcceptableOrUnknown(data['needs_recheck']!, _needsRecheckMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta, deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BalanceCheckpoint map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BalanceCheckpoint(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      accountId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}account_id'])!,
      asOf: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}as_of'])!,
      actualPaise: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}actual_paise'])!,
      source: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}source'])!,
      note: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}note']),
      needsRecheck: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}needs_recheck'])!,
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
      deletedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
    );
  }

  @override
  $BalanceCheckpointsTable createAlias(String alias) {
    return $BalanceCheckpointsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class BalanceCheckpoint extends DataClass implements Insertable<BalanceCheckpoint> {
  final String id;
  final String accountId;
  final int asOf;
  final int actualPaise;

  /// manual for now; later sources arrive with their phases.
  final String source;
  final String? note;

  /// Set when something dated before this check is edited.
  final bool needsRecheck;
  final int createdAt;
  final int? deletedAt;
  const BalanceCheckpoint({
    required this.id,
    required this.accountId,
    required this.asOf,
    required this.actualPaise,
    required this.source,
    this.note,
    required this.needsRecheck,
    required this.createdAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['account_id'] = Variable<String>(accountId);
    map['as_of'] = Variable<int>(asOf);
    map['actual_paise'] = Variable<int>(actualPaise);
    map['source'] = Variable<String>(source);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['needs_recheck'] = Variable<bool>(needsRecheck);
    map['created_at'] = Variable<int>(createdAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    return map;
  }

  BalanceCheckpointsCompanion toCompanion(bool nullToAbsent) {
    return BalanceCheckpointsCompanion(
      id: Value(id),
      accountId: Value(accountId),
      asOf: Value(asOf),
      actualPaise: Value(actualPaise),
      source: Value(source),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      needsRecheck: Value(needsRecheck),
      createdAt: Value(createdAt),
      deletedAt: deletedAt == null && nullToAbsent ? const Value.absent() : Value(deletedAt),
    );
  }

  factory BalanceCheckpoint.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BalanceCheckpoint(
      id: serializer.fromJson<String>(json['id']),
      accountId: serializer.fromJson<String>(json['accountId']),
      asOf: serializer.fromJson<int>(json['asOf']),
      actualPaise: serializer.fromJson<int>(json['actualPaise']),
      source: serializer.fromJson<String>(json['source']),
      note: serializer.fromJson<String?>(json['note']),
      needsRecheck: serializer.fromJson<bool>(json['needsRecheck']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'accountId': serializer.toJson<String>(accountId),
      'asOf': serializer.toJson<int>(asOf),
      'actualPaise': serializer.toJson<int>(actualPaise),
      'source': serializer.toJson<String>(source),
      'note': serializer.toJson<String?>(note),
      'needsRecheck': serializer.toJson<bool>(needsRecheck),
      'createdAt': serializer.toJson<int>(createdAt),
      'deletedAt': serializer.toJson<int?>(deletedAt),
    };
  }

  BalanceCheckpoint copyWith({
    String? id,
    String? accountId,
    int? asOf,
    int? actualPaise,
    String? source,
    Value<String?> note = const Value.absent(),
    bool? needsRecheck,
    int? createdAt,
    Value<int?> deletedAt = const Value.absent(),
  }) => BalanceCheckpoint(
    id: id ?? this.id,
    accountId: accountId ?? this.accountId,
    asOf: asOf ?? this.asOf,
    actualPaise: actualPaise ?? this.actualPaise,
    source: source ?? this.source,
    note: note.present ? note.value : this.note,
    needsRecheck: needsRecheck ?? this.needsRecheck,
    createdAt: createdAt ?? this.createdAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  BalanceCheckpoint copyWithCompanion(BalanceCheckpointsCompanion data) {
    return BalanceCheckpoint(
      id: data.id.present ? data.id.value : this.id,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      asOf: data.asOf.present ? data.asOf.value : this.asOf,
      actualPaise: data.actualPaise.present ? data.actualPaise.value : this.actualPaise,
      source: data.source.present ? data.source.value : this.source,
      note: data.note.present ? data.note.value : this.note,
      needsRecheck: data.needsRecheck.present ? data.needsRecheck.value : this.needsRecheck,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BalanceCheckpoint(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('asOf: $asOf, ')
          ..write('actualPaise: $actualPaise, ')
          ..write('source: $source, ')
          ..write('note: $note, ')
          ..write('needsRecheck: $needsRecheck, ')
          ..write('createdAt: $createdAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, accountId, asOf, actualPaise, source, note, needsRecheck, createdAt, deletedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BalanceCheckpoint &&
          other.id == this.id &&
          other.accountId == this.accountId &&
          other.asOf == this.asOf &&
          other.actualPaise == this.actualPaise &&
          other.source == this.source &&
          other.note == this.note &&
          other.needsRecheck == this.needsRecheck &&
          other.createdAt == this.createdAt &&
          other.deletedAt == this.deletedAt);
}

class BalanceCheckpointsCompanion extends UpdateCompanion<BalanceCheckpoint> {
  final Value<String> id;
  final Value<String> accountId;
  final Value<int> asOf;
  final Value<int> actualPaise;
  final Value<String> source;
  final Value<String?> note;
  final Value<bool> needsRecheck;
  final Value<int> createdAt;
  final Value<int?> deletedAt;
  final Value<int> rowid;
  const BalanceCheckpointsCompanion({
    this.id = const Value.absent(),
    this.accountId = const Value.absent(),
    this.asOf = const Value.absent(),
    this.actualPaise = const Value.absent(),
    this.source = const Value.absent(),
    this.note = const Value.absent(),
    this.needsRecheck = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BalanceCheckpointsCompanion.insert({
    required String id,
    required String accountId,
    required int asOf,
    required int actualPaise,
    required String source,
    this.note = const Value.absent(),
    this.needsRecheck = const Value.absent(),
    required int createdAt,
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       accountId = Value(accountId),
       asOf = Value(asOf),
       actualPaise = Value(actualPaise),
       source = Value(source),
       createdAt = Value(createdAt);
  static Insertable<BalanceCheckpoint> custom({
    Expression<String>? id,
    Expression<String>? accountId,
    Expression<int>? asOf,
    Expression<int>? actualPaise,
    Expression<String>? source,
    Expression<String>? note,
    Expression<bool>? needsRecheck,
    Expression<int>? createdAt,
    Expression<int>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (accountId != null) 'account_id': accountId,
      if (asOf != null) 'as_of': asOf,
      if (actualPaise != null) 'actual_paise': actualPaise,
      if (source != null) 'source': source,
      if (note != null) 'note': note,
      if (needsRecheck != null) 'needs_recheck': needsRecheck,
      if (createdAt != null) 'created_at': createdAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BalanceCheckpointsCompanion copyWith({
    Value<String>? id,
    Value<String>? accountId,
    Value<int>? asOf,
    Value<int>? actualPaise,
    Value<String>? source,
    Value<String?>? note,
    Value<bool>? needsRecheck,
    Value<int>? createdAt,
    Value<int?>? deletedAt,
    Value<int>? rowid,
  }) {
    return BalanceCheckpointsCompanion(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      asOf: asOf ?? this.asOf,
      actualPaise: actualPaise ?? this.actualPaise,
      source: source ?? this.source,
      note: note ?? this.note,
      needsRecheck: needsRecheck ?? this.needsRecheck,
      createdAt: createdAt ?? this.createdAt,
      deletedAt: deletedAt ?? this.deletedAt,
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
    if (asOf.present) {
      map['as_of'] = Variable<int>(asOf.value);
    }
    if (actualPaise.present) {
      map['actual_paise'] = Variable<int>(actualPaise.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (needsRecheck.present) {
      map['needs_recheck'] = Variable<bool>(needsRecheck.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BalanceCheckpointsCompanion(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('asOf: $asOf, ')
          ..write('actualPaise: $actualPaise, ')
          ..write('source: $source, ')
          ..write('note: $note, ')
          ..write('needsRecheck: $needsRecheck, ')
          ..write('createdAt: $createdAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BackupConfigsTable extends BackupConfigs with TableInfo<$BackupConfigsTable, BackupConfig> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BackupConfigsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    check: () => id.equals(1),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _folderUriMeta = const VerificationMeta('folderUri');
  @override
  late final GeneratedColumn<String> folderUri = GeneratedColumn<String>(
    'folder_uri',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _folderNameMeta = const VerificationMeta('folderName');
  @override
  late final GeneratedColumn<String> folderName = GeneratedColumn<String>(
    'folder_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _setUpAtMeta = const VerificationMeta('setUpAt');
  @override
  late final GeneratedColumn<int> setUpAt = GeneratedColumn<int>(
    'set_up_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, folderUri, folderName, setUpAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'backup_configs';
  @override
  VerificationContext validateIntegrity(Insertable<BackupConfig> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('folder_uri')) {
      context.handle(_folderUriMeta, folderUri.isAcceptableOrUnknown(data['folder_uri']!, _folderUriMeta));
    } else if (isInserting) {
      context.missing(_folderUriMeta);
    }
    if (data.containsKey('folder_name')) {
      context.handle(_folderNameMeta, folderName.isAcceptableOrUnknown(data['folder_name']!, _folderNameMeta));
    } else if (isInserting) {
      context.missing(_folderNameMeta);
    }
    if (data.containsKey('set_up_at')) {
      context.handle(_setUpAtMeta, setUpAt.isAcceptableOrUnknown(data['set_up_at']!, _setUpAtMeta));
    } else if (isInserting) {
      context.missing(_setUpAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BackupConfig map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BackupConfig(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      folderUri: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}folder_uri'])!,
      folderName: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}folder_name'])!,
      setUpAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}set_up_at'])!,
    );
  }

  @override
  $BackupConfigsTable createAlias(String alias) {
    return $BackupConfigsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class BackupConfig extends DataClass implements Insertable<BackupConfig> {
  final int id;

  /// The folder picked in the system picker (a tree URI), and what to show.
  final String folderUri;
  final String folderName;
  final int setUpAt;
  const BackupConfig({required this.id, required this.folderUri, required this.folderName, required this.setUpAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['folder_uri'] = Variable<String>(folderUri);
    map['folder_name'] = Variable<String>(folderName);
    map['set_up_at'] = Variable<int>(setUpAt);
    return map;
  }

  BackupConfigsCompanion toCompanion(bool nullToAbsent) {
    return BackupConfigsCompanion(
      id: Value(id),
      folderUri: Value(folderUri),
      folderName: Value(folderName),
      setUpAt: Value(setUpAt),
    );
  }

  factory BackupConfig.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BackupConfig(
      id: serializer.fromJson<int>(json['id']),
      folderUri: serializer.fromJson<String>(json['folderUri']),
      folderName: serializer.fromJson<String>(json['folderName']),
      setUpAt: serializer.fromJson<int>(json['setUpAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'folderUri': serializer.toJson<String>(folderUri),
      'folderName': serializer.toJson<String>(folderName),
      'setUpAt': serializer.toJson<int>(setUpAt),
    };
  }

  BackupConfig copyWith({int? id, String? folderUri, String? folderName, int? setUpAt}) => BackupConfig(
    id: id ?? this.id,
    folderUri: folderUri ?? this.folderUri,
    folderName: folderName ?? this.folderName,
    setUpAt: setUpAt ?? this.setUpAt,
  );
  BackupConfig copyWithCompanion(BackupConfigsCompanion data) {
    return BackupConfig(
      id: data.id.present ? data.id.value : this.id,
      folderUri: data.folderUri.present ? data.folderUri.value : this.folderUri,
      folderName: data.folderName.present ? data.folderName.value : this.folderName,
      setUpAt: data.setUpAt.present ? data.setUpAt.value : this.setUpAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BackupConfig(')
          ..write('id: $id, ')
          ..write('folderUri: $folderUri, ')
          ..write('folderName: $folderName, ')
          ..write('setUpAt: $setUpAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, folderUri, folderName, setUpAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BackupConfig &&
          other.id == this.id &&
          other.folderUri == this.folderUri &&
          other.folderName == this.folderName &&
          other.setUpAt == this.setUpAt);
}

class BackupConfigsCompanion extends UpdateCompanion<BackupConfig> {
  final Value<int> id;
  final Value<String> folderUri;
  final Value<String> folderName;
  final Value<int> setUpAt;
  const BackupConfigsCompanion({
    this.id = const Value.absent(),
    this.folderUri = const Value.absent(),
    this.folderName = const Value.absent(),
    this.setUpAt = const Value.absent(),
  });
  BackupConfigsCompanion.insert({
    this.id = const Value.absent(),
    required String folderUri,
    required String folderName,
    required int setUpAt,
  }) : folderUri = Value(folderUri),
       folderName = Value(folderName),
       setUpAt = Value(setUpAt);
  static Insertable<BackupConfig> custom({
    Expression<int>? id,
    Expression<String>? folderUri,
    Expression<String>? folderName,
    Expression<int>? setUpAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (folderUri != null) 'folder_uri': folderUri,
      if (folderName != null) 'folder_name': folderName,
      if (setUpAt != null) 'set_up_at': setUpAt,
    });
  }

  BackupConfigsCompanion copyWith({
    Value<int>? id,
    Value<String>? folderUri,
    Value<String>? folderName,
    Value<int>? setUpAt,
  }) {
    return BackupConfigsCompanion(
      id: id ?? this.id,
      folderUri: folderUri ?? this.folderUri,
      folderName: folderName ?? this.folderName,
      setUpAt: setUpAt ?? this.setUpAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (folderUri.present) {
      map['folder_uri'] = Variable<String>(folderUri.value);
    }
    if (folderName.present) {
      map['folder_name'] = Variable<String>(folderName.value);
    }
    if (setUpAt.present) {
      map['set_up_at'] = Variable<int>(setUpAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BackupConfigsCompanion(')
          ..write('id: $id, ')
          ..write('folderUri: $folderUri, ')
          ..write('folderName: $folderName, ')
          ..write('setUpAt: $setUpAt')
          ..write(')'))
        .toString();
  }
}

class $BackupRunsTable extends BackupRuns with TableInfo<$BackupRunsTable, BackupRun> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BackupRunsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _folderUriMeta = const VerificationMeta('folderUri');
  @override
  late final GeneratedColumn<String> folderUri = GeneratedColumn<String>(
    'folder_uri',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta('startedAt');
  @override
  late final GeneratedColumn<int> startedAt = GeneratedColumn<int>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    check: () => status.isIn(const ['written', 'verified', 'failed']),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _filesMeta = const VerificationMeta('files');
  @override
  late final GeneratedColumn<String> files = GeneratedColumn<String>(
    'files',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _totalBytesMeta = const VerificationMeta('totalBytes');
  @override
  late final GeneratedColumn<int> totalBytes = GeneratedColumn<int>(
    'total_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _finishedAtMeta = const VerificationMeta('finishedAt');
  @override
  late final GeneratedColumn<int> finishedAt = GeneratedColumn<int>(
    'finished_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, folderUri, startedAt, status, files, totalBytes, finishedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'backup_runs';
  @override
  VerificationContext validateIntegrity(Insertable<BackupRun> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('folder_uri')) {
      context.handle(_folderUriMeta, folderUri.isAcceptableOrUnknown(data['folder_uri']!, _folderUriMeta));
    } else if (isInserting) {
      context.missing(_folderUriMeta);
    }
    if (data.containsKey('started_at')) {
      context.handle(_startedAtMeta, startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta));
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta, status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('files')) {
      context.handle(_filesMeta, files.isAcceptableOrUnknown(data['files']!, _filesMeta));
    }
    if (data.containsKey('total_bytes')) {
      context.handle(_totalBytesMeta, totalBytes.isAcceptableOrUnknown(data['total_bytes']!, _totalBytesMeta));
    }
    if (data.containsKey('finished_at')) {
      context.handle(_finishedAtMeta, finishedAt.isAcceptableOrUnknown(data['finished_at']!, _finishedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BackupRun map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BackupRun(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      folderUri: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}folder_uri'])!,
      startedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}started_at'])!,
      status: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      files: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}files'])!,
      totalBytes: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}total_bytes'])!,
      finishedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}finished_at']),
    );
  }

  @override
  $BackupRunsTable createAlias(String alias) {
    return $BackupRunsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class BackupRun extends DataClass implements Insertable<BackupRun> {
  /// Also in the file names: `loopd-<id>.lpdb`.
  final String id;
  final String folderUri;
  final int startedAt;

  /// written (not yet read back), verified, or failed.
  final String status;

  /// The files of the run, as a JSON list; empty until written.
  final String files;
  final int totalBytes;
  final int? finishedAt;
  const BackupRun({
    required this.id,
    required this.folderUri,
    required this.startedAt,
    required this.status,
    required this.files,
    required this.totalBytes,
    this.finishedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['folder_uri'] = Variable<String>(folderUri);
    map['started_at'] = Variable<int>(startedAt);
    map['status'] = Variable<String>(status);
    map['files'] = Variable<String>(files);
    map['total_bytes'] = Variable<int>(totalBytes);
    if (!nullToAbsent || finishedAt != null) {
      map['finished_at'] = Variable<int>(finishedAt);
    }
    return map;
  }

  BackupRunsCompanion toCompanion(bool nullToAbsent) {
    return BackupRunsCompanion(
      id: Value(id),
      folderUri: Value(folderUri),
      startedAt: Value(startedAt),
      status: Value(status),
      files: Value(files),
      totalBytes: Value(totalBytes),
      finishedAt: finishedAt == null && nullToAbsent ? const Value.absent() : Value(finishedAt),
    );
  }

  factory BackupRun.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BackupRun(
      id: serializer.fromJson<String>(json['id']),
      folderUri: serializer.fromJson<String>(json['folderUri']),
      startedAt: serializer.fromJson<int>(json['startedAt']),
      status: serializer.fromJson<String>(json['status']),
      files: serializer.fromJson<String>(json['files']),
      totalBytes: serializer.fromJson<int>(json['totalBytes']),
      finishedAt: serializer.fromJson<int?>(json['finishedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'folderUri': serializer.toJson<String>(folderUri),
      'startedAt': serializer.toJson<int>(startedAt),
      'status': serializer.toJson<String>(status),
      'files': serializer.toJson<String>(files),
      'totalBytes': serializer.toJson<int>(totalBytes),
      'finishedAt': serializer.toJson<int?>(finishedAt),
    };
  }

  BackupRun copyWith({
    String? id,
    String? folderUri,
    int? startedAt,
    String? status,
    String? files,
    int? totalBytes,
    Value<int?> finishedAt = const Value.absent(),
  }) => BackupRun(
    id: id ?? this.id,
    folderUri: folderUri ?? this.folderUri,
    startedAt: startedAt ?? this.startedAt,
    status: status ?? this.status,
    files: files ?? this.files,
    totalBytes: totalBytes ?? this.totalBytes,
    finishedAt: finishedAt.present ? finishedAt.value : this.finishedAt,
  );
  BackupRun copyWithCompanion(BackupRunsCompanion data) {
    return BackupRun(
      id: data.id.present ? data.id.value : this.id,
      folderUri: data.folderUri.present ? data.folderUri.value : this.folderUri,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      status: data.status.present ? data.status.value : this.status,
      files: data.files.present ? data.files.value : this.files,
      totalBytes: data.totalBytes.present ? data.totalBytes.value : this.totalBytes,
      finishedAt: data.finishedAt.present ? data.finishedAt.value : this.finishedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BackupRun(')
          ..write('id: $id, ')
          ..write('folderUri: $folderUri, ')
          ..write('startedAt: $startedAt, ')
          ..write('status: $status, ')
          ..write('files: $files, ')
          ..write('totalBytes: $totalBytes, ')
          ..write('finishedAt: $finishedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, folderUri, startedAt, status, files, totalBytes, finishedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BackupRun &&
          other.id == this.id &&
          other.folderUri == this.folderUri &&
          other.startedAt == this.startedAt &&
          other.status == this.status &&
          other.files == this.files &&
          other.totalBytes == this.totalBytes &&
          other.finishedAt == this.finishedAt);
}

class BackupRunsCompanion extends UpdateCompanion<BackupRun> {
  final Value<String> id;
  final Value<String> folderUri;
  final Value<int> startedAt;
  final Value<String> status;
  final Value<String> files;
  final Value<int> totalBytes;
  final Value<int?> finishedAt;
  final Value<int> rowid;
  const BackupRunsCompanion({
    this.id = const Value.absent(),
    this.folderUri = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.status = const Value.absent(),
    this.files = const Value.absent(),
    this.totalBytes = const Value.absent(),
    this.finishedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BackupRunsCompanion.insert({
    required String id,
    required String folderUri,
    required int startedAt,
    required String status,
    this.files = const Value.absent(),
    this.totalBytes = const Value.absent(),
    this.finishedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       folderUri = Value(folderUri),
       startedAt = Value(startedAt),
       status = Value(status);
  static Insertable<BackupRun> custom({
    Expression<String>? id,
    Expression<String>? folderUri,
    Expression<int>? startedAt,
    Expression<String>? status,
    Expression<String>? files,
    Expression<int>? totalBytes,
    Expression<int>? finishedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (folderUri != null) 'folder_uri': folderUri,
      if (startedAt != null) 'started_at': startedAt,
      if (status != null) 'status': status,
      if (files != null) 'files': files,
      if (totalBytes != null) 'total_bytes': totalBytes,
      if (finishedAt != null) 'finished_at': finishedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BackupRunsCompanion copyWith({
    Value<String>? id,
    Value<String>? folderUri,
    Value<int>? startedAt,
    Value<String>? status,
    Value<String>? files,
    Value<int>? totalBytes,
    Value<int?>? finishedAt,
    Value<int>? rowid,
  }) {
    return BackupRunsCompanion(
      id: id ?? this.id,
      folderUri: folderUri ?? this.folderUri,
      startedAt: startedAt ?? this.startedAt,
      status: status ?? this.status,
      files: files ?? this.files,
      totalBytes: totalBytes ?? this.totalBytes,
      finishedAt: finishedAt ?? this.finishedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (folderUri.present) {
      map['folder_uri'] = Variable<String>(folderUri.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<int>(startedAt.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (files.present) {
      map['files'] = Variable<String>(files.value);
    }
    if (totalBytes.present) {
      map['total_bytes'] = Variable<int>(totalBytes.value);
    }
    if (finishedAt.present) {
      map['finished_at'] = Variable<int>(finishedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BackupRunsCompanion(')
          ..write('id: $id, ')
          ..write('folderUri: $folderUri, ')
          ..write('startedAt: $startedAt, ')
          ..write('status: $status, ')
          ..write('files: $files, ')
          ..write('totalBytes: $totalBytes, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CaptureDraftsTable extends CaptureDrafts with TableInfo<$CaptureDraftsTable, CaptureDraft> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CaptureDraftsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _identityMeta = const VerificationMeta('identity');
  @override
  late final GeneratedColumn<String> identity = GeneratedColumn<String>(
    'identity',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    check: () => source.isIn(const ['sms', 'paste', 'email', 'bill']),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _senderCodeMeta = const VerificationMeta('senderCode');
  @override
  late final GeneratedColumn<String> senderCode = GeneratedColumn<String>(
    'sender_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _receivedAtMeta = const VerificationMeta('receivedAt');
  @override
  late final GeneratedColumn<int> receivedAt = GeneratedColumn<int>(
    'received_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _occurredAtMeta = const VerificationMeta('occurredAt');
  @override
  late final GeneratedColumn<int> occurredAt = GeneratedColumn<int>(
    'occurred_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    check: () => kind.isIn(const ['spend', 'money_in', 'atm', 'card_payment']),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountPaiseMeta = const VerificationMeta('amountPaise');
  @override
  late final GeneratedColumn<int> amountPaise = GeneratedColumn<int>(
    'amount_paise',
    aliasedName,
    false,
    check: () => ComparableExpr(amountPaise).isBiggerThanValue(0),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _methodMeta = const VerificationMeta('method');
  @override
  late final GeneratedColumn<String> method = GeneratedColumn<String>(
    'method',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _channelMeta = const VerificationMeta('channel');
  @override
  late final GeneratedColumn<String> channel = GeneratedColumn<String>(
    'channel',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _last4Meta = const VerificationMeta('last4');
  @override
  late final GeneratedColumn<String> last4 = GeneratedColumn<String>(
    'last4',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _payeeMeta = const VerificationMeta('payee');
  @override
  late final GeneratedColumn<String> payee = GeneratedColumn<String>(
    'payee',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _toPersonMeta = const VerificationMeta('toPerson');
  @override
  late final GeneratedColumn<bool> toPerson = GeneratedColumn<bool>(
    'to_person',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("to_person" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _referenceMeta = const VerificationMeta('reference');
  @override
  late final GeneratedColumn<String> reference = GeneratedColumn<String>(
    'reference',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta('accountId');
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta('categoryId');
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    check: () => status.isIn(const ['pending', 'confirmed', 'dismissed', 'deleted', 'linked']),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _transactionIdMeta = const VerificationMeta('transactionId');
  @override
  late final GeneratedColumn<String> transactionId = GeneratedColumn<String>(
    'transaction_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _batchMeta = const VerificationMeta('batch');
  @override
  late final GeneratedColumn<String> batch = GeneratedColumn<String>(
    'batch',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _settledWithMeta = const VerificationMeta('settledWith');
  @override
  late final GeneratedColumn<String> settledWith = GeneratedColumn<String>(
    'settled_with',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lentAtMeta = const VerificationMeta('lentAt');
  @override
  late final GeneratedColumn<int> lentAt = GeneratedColumn<int>(
    'lent_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ownTransferToMeta = const VerificationMeta('ownTransferTo');
  @override
  late final GeneratedColumn<String> ownTransferTo = GeneratedColumn<String>(
    'own_transfer_to',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    identity,
    source,
    senderCode,
    body,
    receivedAt,
    occurredAt,
    kind,
    amountPaise,
    method,
    channel,
    last4,
    payee,
    toPerson,
    reference,
    accountId,
    categoryId,
    status,
    transactionId,
    batch,
    settledWith,
    lentAt,
    ownTransferTo,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'capture_drafts';
  @override
  VerificationContext validateIntegrity(Insertable<CaptureDraft> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('identity')) {
      context.handle(_identityMeta, identity.isAcceptableOrUnknown(data['identity']!, _identityMeta));
    } else if (isInserting) {
      context.missing(_identityMeta);
    }
    if (data.containsKey('source')) {
      context.handle(_sourceMeta, source.isAcceptableOrUnknown(data['source']!, _sourceMeta));
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('sender_code')) {
      context.handle(_senderCodeMeta, senderCode.isAcceptableOrUnknown(data['sender_code']!, _senderCodeMeta));
    }
    if (data.containsKey('body')) {
      context.handle(_bodyMeta, body.isAcceptableOrUnknown(data['body']!, _bodyMeta));
    }
    if (data.containsKey('received_at')) {
      context.handle(_receivedAtMeta, receivedAt.isAcceptableOrUnknown(data['received_at']!, _receivedAtMeta));
    } else if (isInserting) {
      context.missing(_receivedAtMeta);
    }
    if (data.containsKey('occurred_at')) {
      context.handle(_occurredAtMeta, occurredAt.isAcceptableOrUnknown(data['occurred_at']!, _occurredAtMeta));
    } else if (isInserting) {
      context.missing(_occurredAtMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(_kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('amount_paise')) {
      context.handle(_amountPaiseMeta, amountPaise.isAcceptableOrUnknown(data['amount_paise']!, _amountPaiseMeta));
    } else if (isInserting) {
      context.missing(_amountPaiseMeta);
    }
    if (data.containsKey('method')) {
      context.handle(_methodMeta, method.isAcceptableOrUnknown(data['method']!, _methodMeta));
    }
    if (data.containsKey('channel')) {
      context.handle(_channelMeta, channel.isAcceptableOrUnknown(data['channel']!, _channelMeta));
    }
    if (data.containsKey('last4')) {
      context.handle(_last4Meta, last4.isAcceptableOrUnknown(data['last4']!, _last4Meta));
    }
    if (data.containsKey('payee')) {
      context.handle(_payeeMeta, payee.isAcceptableOrUnknown(data['payee']!, _payeeMeta));
    }
    if (data.containsKey('to_person')) {
      context.handle(_toPersonMeta, toPerson.isAcceptableOrUnknown(data['to_person']!, _toPersonMeta));
    }
    if (data.containsKey('reference')) {
      context.handle(_referenceMeta, reference.isAcceptableOrUnknown(data['reference']!, _referenceMeta));
    }
    if (data.containsKey('account_id')) {
      context.handle(_accountIdMeta, accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta));
    }
    if (data.containsKey('category_id')) {
      context.handle(_categoryIdMeta, categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta));
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta, status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('transaction_id')) {
      context.handle(
        _transactionIdMeta,
        transactionId.isAcceptableOrUnknown(data['transaction_id']!, _transactionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_transactionIdMeta);
    }
    if (data.containsKey('batch')) {
      context.handle(_batchMeta, batch.isAcceptableOrUnknown(data['batch']!, _batchMeta));
    }
    if (data.containsKey('settled_with')) {
      context.handle(_settledWithMeta, settledWith.isAcceptableOrUnknown(data['settled_with']!, _settledWithMeta));
    }
    if (data.containsKey('lent_at')) {
      context.handle(_lentAtMeta, lentAt.isAcceptableOrUnknown(data['lent_at']!, _lentAtMeta));
    }
    if (data.containsKey('own_transfer_to')) {
      context.handle(
        _ownTransferToMeta,
        ownTransferTo.isAcceptableOrUnknown(data['own_transfer_to']!, _ownTransferToMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta, updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CaptureDraft map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CaptureDraft(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      identity: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}identity'])!,
      source: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}source'])!,
      senderCode: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}sender_code']),
      body: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}body']),
      receivedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}received_at'])!,
      occurredAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}occurred_at'])!,
      kind: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      amountPaise: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}amount_paise'])!,
      method: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}method']),
      channel: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}channel']),
      last4: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}last4']),
      payee: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}payee']),
      toPerson: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}to_person'])!,
      reference: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}reference']),
      accountId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}account_id']),
      categoryId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}category_id']),
      status: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      transactionId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}transaction_id'])!,
      batch: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}batch']),
      settledWith: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}settled_with']),
      lentAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}lent_at']),
      ownTransferTo: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}own_transfer_to']),
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $CaptureDraftsTable createAlias(String alias) {
    return $CaptureDraftsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class CaptureDraft extends DataClass implements Insertable<CaptureDraft> {
  final String id;

  /// The SMS identity (sender code and text), so a message read twice, by
  /// the receiver and a scan or after a reinstall, is kept once.
  final String identity;

  /// sms or paste (Phase 3, round 15), email: a bank alert email (Phase 6),
  /// or bill: a card bill paid more than its expenses, worked out by Loopd
  /// (B5, Phase 6, part 5).
  final String source;

  /// The six-letter sender code, such as FEDBNK.
  final String? senderCode;

  /// The message itself, kept only while it waits; it is removed once the
  /// item is confirmed or dismissed (owner, 21 Nov 2026).
  final String? body;
  final int receivedAt;

  /// When it happened, as the message says.
  final int occurredAt;

  /// spend, money_in, atm or card_payment. Only spend can become an expense.
  final String kind;
  final int amountPaise;

  /// A payment method's stored name (upi, credit_card, debit_card, …); null
  /// when the message does not say how it was paid.
  final String? method;

  /// upi_qr for a card paid by UPI QR; bill_app for a card bill told by the
  /// app that paid it, which is never copied to an expense.
  final String? channel;

  /// The last digits the message shows: four, or only two or three. The
  /// missing ones are never filled in (owner, 1 Dec 2026).
  final String? last4;

  /// The shop or person, as the message writes it.
  final String? payee;
  final bool toPerson;
  final String? reference;

  /// The bank account or card the message was matched to; null when none of
  /// the saved ones fits.
  final String? accountId;

  /// The category remembered for this shop, if any.
  final String? categoryId;

  /// pending (in the Review Inbox), confirmed, dismissed, deleted, or linked
  /// (attached as evidence to what was typed in by hand).
  final String status;

  /// The id the transaction gets when this is confirmed (ADR 0007).
  final String transactionId;

  /// The first-run import it came from, if any.
  final String? batch;

  /// For money that arrived: the money-out item it was dismissed with. It is
  /// used for one transfer or card bill only, never for a later payment of
  /// the same amount. For a second message about one card bill: the first.
  /// For the SMS and the email of one payment: the one that came first
  /// (Phase 6).
  final String? settledWith;

  /// When the owner said "I lent it"; null when they have not. A lent item
  /// stays pending until it is added to Lending, and is never spending. It
  /// keeps this once added, so Undo puts it back under Lent.
  final int? lentAt;

  /// For money out Loopd closed by itself, as a self transfer there is no
  /// doubt about (owner, 31 Dec 2026): the account it went to. Null for
  /// everything the owner answered.
  final String? ownTransferTo;
  final int createdAt;
  final int updatedAt;
  const CaptureDraft({
    required this.id,
    required this.identity,
    required this.source,
    this.senderCode,
    this.body,
    required this.receivedAt,
    required this.occurredAt,
    required this.kind,
    required this.amountPaise,
    this.method,
    this.channel,
    this.last4,
    this.payee,
    required this.toPerson,
    this.reference,
    this.accountId,
    this.categoryId,
    required this.status,
    required this.transactionId,
    this.batch,
    this.settledWith,
    this.lentAt,
    this.ownTransferTo,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['identity'] = Variable<String>(identity);
    map['source'] = Variable<String>(source);
    if (!nullToAbsent || senderCode != null) {
      map['sender_code'] = Variable<String>(senderCode);
    }
    if (!nullToAbsent || body != null) {
      map['body'] = Variable<String>(body);
    }
    map['received_at'] = Variable<int>(receivedAt);
    map['occurred_at'] = Variable<int>(occurredAt);
    map['kind'] = Variable<String>(kind);
    map['amount_paise'] = Variable<int>(amountPaise);
    if (!nullToAbsent || method != null) {
      map['method'] = Variable<String>(method);
    }
    if (!nullToAbsent || channel != null) {
      map['channel'] = Variable<String>(channel);
    }
    if (!nullToAbsent || last4 != null) {
      map['last4'] = Variable<String>(last4);
    }
    if (!nullToAbsent || payee != null) {
      map['payee'] = Variable<String>(payee);
    }
    map['to_person'] = Variable<bool>(toPerson);
    if (!nullToAbsent || reference != null) {
      map['reference'] = Variable<String>(reference);
    }
    if (!nullToAbsent || accountId != null) {
      map['account_id'] = Variable<String>(accountId);
    }
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    map['status'] = Variable<String>(status);
    map['transaction_id'] = Variable<String>(transactionId);
    if (!nullToAbsent || batch != null) {
      map['batch'] = Variable<String>(batch);
    }
    if (!nullToAbsent || settledWith != null) {
      map['settled_with'] = Variable<String>(settledWith);
    }
    if (!nullToAbsent || lentAt != null) {
      map['lent_at'] = Variable<int>(lentAt);
    }
    if (!nullToAbsent || ownTransferTo != null) {
      map['own_transfer_to'] = Variable<String>(ownTransferTo);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  CaptureDraftsCompanion toCompanion(bool nullToAbsent) {
    return CaptureDraftsCompanion(
      id: Value(id),
      identity: Value(identity),
      source: Value(source),
      senderCode: senderCode == null && nullToAbsent ? const Value.absent() : Value(senderCode),
      body: body == null && nullToAbsent ? const Value.absent() : Value(body),
      receivedAt: Value(receivedAt),
      occurredAt: Value(occurredAt),
      kind: Value(kind),
      amountPaise: Value(amountPaise),
      method: method == null && nullToAbsent ? const Value.absent() : Value(method),
      channel: channel == null && nullToAbsent ? const Value.absent() : Value(channel),
      last4: last4 == null && nullToAbsent ? const Value.absent() : Value(last4),
      payee: payee == null && nullToAbsent ? const Value.absent() : Value(payee),
      toPerson: Value(toPerson),
      reference: reference == null && nullToAbsent ? const Value.absent() : Value(reference),
      accountId: accountId == null && nullToAbsent ? const Value.absent() : Value(accountId),
      categoryId: categoryId == null && nullToAbsent ? const Value.absent() : Value(categoryId),
      status: Value(status),
      transactionId: Value(transactionId),
      batch: batch == null && nullToAbsent ? const Value.absent() : Value(batch),
      settledWith: settledWith == null && nullToAbsent ? const Value.absent() : Value(settledWith),
      lentAt: lentAt == null && nullToAbsent ? const Value.absent() : Value(lentAt),
      ownTransferTo: ownTransferTo == null && nullToAbsent ? const Value.absent() : Value(ownTransferTo),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory CaptureDraft.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CaptureDraft(
      id: serializer.fromJson<String>(json['id']),
      identity: serializer.fromJson<String>(json['identity']),
      source: serializer.fromJson<String>(json['source']),
      senderCode: serializer.fromJson<String?>(json['senderCode']),
      body: serializer.fromJson<String?>(json['body']),
      receivedAt: serializer.fromJson<int>(json['receivedAt']),
      occurredAt: serializer.fromJson<int>(json['occurredAt']),
      kind: serializer.fromJson<String>(json['kind']),
      amountPaise: serializer.fromJson<int>(json['amountPaise']),
      method: serializer.fromJson<String?>(json['method']),
      channel: serializer.fromJson<String?>(json['channel']),
      last4: serializer.fromJson<String?>(json['last4']),
      payee: serializer.fromJson<String?>(json['payee']),
      toPerson: serializer.fromJson<bool>(json['toPerson']),
      reference: serializer.fromJson<String?>(json['reference']),
      accountId: serializer.fromJson<String?>(json['accountId']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      status: serializer.fromJson<String>(json['status']),
      transactionId: serializer.fromJson<String>(json['transactionId']),
      batch: serializer.fromJson<String?>(json['batch']),
      settledWith: serializer.fromJson<String?>(json['settledWith']),
      lentAt: serializer.fromJson<int?>(json['lentAt']),
      ownTransferTo: serializer.fromJson<String?>(json['ownTransferTo']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'identity': serializer.toJson<String>(identity),
      'source': serializer.toJson<String>(source),
      'senderCode': serializer.toJson<String?>(senderCode),
      'body': serializer.toJson<String?>(body),
      'receivedAt': serializer.toJson<int>(receivedAt),
      'occurredAt': serializer.toJson<int>(occurredAt),
      'kind': serializer.toJson<String>(kind),
      'amountPaise': serializer.toJson<int>(amountPaise),
      'method': serializer.toJson<String?>(method),
      'channel': serializer.toJson<String?>(channel),
      'last4': serializer.toJson<String?>(last4),
      'payee': serializer.toJson<String?>(payee),
      'toPerson': serializer.toJson<bool>(toPerson),
      'reference': serializer.toJson<String?>(reference),
      'accountId': serializer.toJson<String?>(accountId),
      'categoryId': serializer.toJson<String?>(categoryId),
      'status': serializer.toJson<String>(status),
      'transactionId': serializer.toJson<String>(transactionId),
      'batch': serializer.toJson<String?>(batch),
      'settledWith': serializer.toJson<String?>(settledWith),
      'lentAt': serializer.toJson<int?>(lentAt),
      'ownTransferTo': serializer.toJson<String?>(ownTransferTo),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  CaptureDraft copyWith({
    String? id,
    String? identity,
    String? source,
    Value<String?> senderCode = const Value.absent(),
    Value<String?> body = const Value.absent(),
    int? receivedAt,
    int? occurredAt,
    String? kind,
    int? amountPaise,
    Value<String?> method = const Value.absent(),
    Value<String?> channel = const Value.absent(),
    Value<String?> last4 = const Value.absent(),
    Value<String?> payee = const Value.absent(),
    bool? toPerson,
    Value<String?> reference = const Value.absent(),
    Value<String?> accountId = const Value.absent(),
    Value<String?> categoryId = const Value.absent(),
    String? status,
    String? transactionId,
    Value<String?> batch = const Value.absent(),
    Value<String?> settledWith = const Value.absent(),
    Value<int?> lentAt = const Value.absent(),
    Value<String?> ownTransferTo = const Value.absent(),
    int? createdAt,
    int? updatedAt,
  }) => CaptureDraft(
    id: id ?? this.id,
    identity: identity ?? this.identity,
    source: source ?? this.source,
    senderCode: senderCode.present ? senderCode.value : this.senderCode,
    body: body.present ? body.value : this.body,
    receivedAt: receivedAt ?? this.receivedAt,
    occurredAt: occurredAt ?? this.occurredAt,
    kind: kind ?? this.kind,
    amountPaise: amountPaise ?? this.amountPaise,
    method: method.present ? method.value : this.method,
    channel: channel.present ? channel.value : this.channel,
    last4: last4.present ? last4.value : this.last4,
    payee: payee.present ? payee.value : this.payee,
    toPerson: toPerson ?? this.toPerson,
    reference: reference.present ? reference.value : this.reference,
    accountId: accountId.present ? accountId.value : this.accountId,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    status: status ?? this.status,
    transactionId: transactionId ?? this.transactionId,
    batch: batch.present ? batch.value : this.batch,
    settledWith: settledWith.present ? settledWith.value : this.settledWith,
    lentAt: lentAt.present ? lentAt.value : this.lentAt,
    ownTransferTo: ownTransferTo.present ? ownTransferTo.value : this.ownTransferTo,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CaptureDraft copyWithCompanion(CaptureDraftsCompanion data) {
    return CaptureDraft(
      id: data.id.present ? data.id.value : this.id,
      identity: data.identity.present ? data.identity.value : this.identity,
      source: data.source.present ? data.source.value : this.source,
      senderCode: data.senderCode.present ? data.senderCode.value : this.senderCode,
      body: data.body.present ? data.body.value : this.body,
      receivedAt: data.receivedAt.present ? data.receivedAt.value : this.receivedAt,
      occurredAt: data.occurredAt.present ? data.occurredAt.value : this.occurredAt,
      kind: data.kind.present ? data.kind.value : this.kind,
      amountPaise: data.amountPaise.present ? data.amountPaise.value : this.amountPaise,
      method: data.method.present ? data.method.value : this.method,
      channel: data.channel.present ? data.channel.value : this.channel,
      last4: data.last4.present ? data.last4.value : this.last4,
      payee: data.payee.present ? data.payee.value : this.payee,
      toPerson: data.toPerson.present ? data.toPerson.value : this.toPerson,
      reference: data.reference.present ? data.reference.value : this.reference,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      categoryId: data.categoryId.present ? data.categoryId.value : this.categoryId,
      status: data.status.present ? data.status.value : this.status,
      transactionId: data.transactionId.present ? data.transactionId.value : this.transactionId,
      batch: data.batch.present ? data.batch.value : this.batch,
      settledWith: data.settledWith.present ? data.settledWith.value : this.settledWith,
      lentAt: data.lentAt.present ? data.lentAt.value : this.lentAt,
      ownTransferTo: data.ownTransferTo.present ? data.ownTransferTo.value : this.ownTransferTo,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CaptureDraft(')
          ..write('id: $id, ')
          ..write('identity: $identity, ')
          ..write('source: $source, ')
          ..write('senderCode: $senderCode, ')
          ..write('body: $body, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('kind: $kind, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('method: $method, ')
          ..write('channel: $channel, ')
          ..write('last4: $last4, ')
          ..write('payee: $payee, ')
          ..write('toPerson: $toPerson, ')
          ..write('reference: $reference, ')
          ..write('accountId: $accountId, ')
          ..write('categoryId: $categoryId, ')
          ..write('status: $status, ')
          ..write('transactionId: $transactionId, ')
          ..write('batch: $batch, ')
          ..write('settledWith: $settledWith, ')
          ..write('lentAt: $lentAt, ')
          ..write('ownTransferTo: $ownTransferTo, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    identity,
    source,
    senderCode,
    body,
    receivedAt,
    occurredAt,
    kind,
    amountPaise,
    method,
    channel,
    last4,
    payee,
    toPerson,
    reference,
    accountId,
    categoryId,
    status,
    transactionId,
    batch,
    settledWith,
    lentAt,
    ownTransferTo,
    createdAt,
    updatedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CaptureDraft &&
          other.id == this.id &&
          other.identity == this.identity &&
          other.source == this.source &&
          other.senderCode == this.senderCode &&
          other.body == this.body &&
          other.receivedAt == this.receivedAt &&
          other.occurredAt == this.occurredAt &&
          other.kind == this.kind &&
          other.amountPaise == this.amountPaise &&
          other.method == this.method &&
          other.channel == this.channel &&
          other.last4 == this.last4 &&
          other.payee == this.payee &&
          other.toPerson == this.toPerson &&
          other.reference == this.reference &&
          other.accountId == this.accountId &&
          other.categoryId == this.categoryId &&
          other.status == this.status &&
          other.transactionId == this.transactionId &&
          other.batch == this.batch &&
          other.settledWith == this.settledWith &&
          other.lentAt == this.lentAt &&
          other.ownTransferTo == this.ownTransferTo &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class CaptureDraftsCompanion extends UpdateCompanion<CaptureDraft> {
  final Value<String> id;
  final Value<String> identity;
  final Value<String> source;
  final Value<String?> senderCode;
  final Value<String?> body;
  final Value<int> receivedAt;
  final Value<int> occurredAt;
  final Value<String> kind;
  final Value<int> amountPaise;
  final Value<String?> method;
  final Value<String?> channel;
  final Value<String?> last4;
  final Value<String?> payee;
  final Value<bool> toPerson;
  final Value<String?> reference;
  final Value<String?> accountId;
  final Value<String?> categoryId;
  final Value<String> status;
  final Value<String> transactionId;
  final Value<String?> batch;
  final Value<String?> settledWith;
  final Value<int?> lentAt;
  final Value<String?> ownTransferTo;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const CaptureDraftsCompanion({
    this.id = const Value.absent(),
    this.identity = const Value.absent(),
    this.source = const Value.absent(),
    this.senderCode = const Value.absent(),
    this.body = const Value.absent(),
    this.receivedAt = const Value.absent(),
    this.occurredAt = const Value.absent(),
    this.kind = const Value.absent(),
    this.amountPaise = const Value.absent(),
    this.method = const Value.absent(),
    this.channel = const Value.absent(),
    this.last4 = const Value.absent(),
    this.payee = const Value.absent(),
    this.toPerson = const Value.absent(),
    this.reference = const Value.absent(),
    this.accountId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.status = const Value.absent(),
    this.transactionId = const Value.absent(),
    this.batch = const Value.absent(),
    this.settledWith = const Value.absent(),
    this.lentAt = const Value.absent(),
    this.ownTransferTo = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CaptureDraftsCompanion.insert({
    required String id,
    required String identity,
    required String source,
    this.senderCode = const Value.absent(),
    this.body = const Value.absent(),
    required int receivedAt,
    required int occurredAt,
    required String kind,
    required int amountPaise,
    this.method = const Value.absent(),
    this.channel = const Value.absent(),
    this.last4 = const Value.absent(),
    this.payee = const Value.absent(),
    this.toPerson = const Value.absent(),
    this.reference = const Value.absent(),
    this.accountId = const Value.absent(),
    this.categoryId = const Value.absent(),
    required String status,
    required String transactionId,
    this.batch = const Value.absent(),
    this.settledWith = const Value.absent(),
    this.lentAt = const Value.absent(),
    this.ownTransferTo = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       identity = Value(identity),
       source = Value(source),
       receivedAt = Value(receivedAt),
       occurredAt = Value(occurredAt),
       kind = Value(kind),
       amountPaise = Value(amountPaise),
       status = Value(status),
       transactionId = Value(transactionId),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<CaptureDraft> custom({
    Expression<String>? id,
    Expression<String>? identity,
    Expression<String>? source,
    Expression<String>? senderCode,
    Expression<String>? body,
    Expression<int>? receivedAt,
    Expression<int>? occurredAt,
    Expression<String>? kind,
    Expression<int>? amountPaise,
    Expression<String>? method,
    Expression<String>? channel,
    Expression<String>? last4,
    Expression<String>? payee,
    Expression<bool>? toPerson,
    Expression<String>? reference,
    Expression<String>? accountId,
    Expression<String>? categoryId,
    Expression<String>? status,
    Expression<String>? transactionId,
    Expression<String>? batch,
    Expression<String>? settledWith,
    Expression<int>? lentAt,
    Expression<String>? ownTransferTo,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (identity != null) 'identity': identity,
      if (source != null) 'source': source,
      if (senderCode != null) 'sender_code': senderCode,
      if (body != null) 'body': body,
      if (receivedAt != null) 'received_at': receivedAt,
      if (occurredAt != null) 'occurred_at': occurredAt,
      if (kind != null) 'kind': kind,
      if (amountPaise != null) 'amount_paise': amountPaise,
      if (method != null) 'method': method,
      if (channel != null) 'channel': channel,
      if (last4 != null) 'last4': last4,
      if (payee != null) 'payee': payee,
      if (toPerson != null) 'to_person': toPerson,
      if (reference != null) 'reference': reference,
      if (accountId != null) 'account_id': accountId,
      if (categoryId != null) 'category_id': categoryId,
      if (status != null) 'status': status,
      if (transactionId != null) 'transaction_id': transactionId,
      if (batch != null) 'batch': batch,
      if (settledWith != null) 'settled_with': settledWith,
      if (lentAt != null) 'lent_at': lentAt,
      if (ownTransferTo != null) 'own_transfer_to': ownTransferTo,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CaptureDraftsCompanion copyWith({
    Value<String>? id,
    Value<String>? identity,
    Value<String>? source,
    Value<String?>? senderCode,
    Value<String?>? body,
    Value<int>? receivedAt,
    Value<int>? occurredAt,
    Value<String>? kind,
    Value<int>? amountPaise,
    Value<String?>? method,
    Value<String?>? channel,
    Value<String?>? last4,
    Value<String?>? payee,
    Value<bool>? toPerson,
    Value<String?>? reference,
    Value<String?>? accountId,
    Value<String?>? categoryId,
    Value<String>? status,
    Value<String>? transactionId,
    Value<String?>? batch,
    Value<String?>? settledWith,
    Value<int?>? lentAt,
    Value<String?>? ownTransferTo,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return CaptureDraftsCompanion(
      id: id ?? this.id,
      identity: identity ?? this.identity,
      source: source ?? this.source,
      senderCode: senderCode ?? this.senderCode,
      body: body ?? this.body,
      receivedAt: receivedAt ?? this.receivedAt,
      occurredAt: occurredAt ?? this.occurredAt,
      kind: kind ?? this.kind,
      amountPaise: amountPaise ?? this.amountPaise,
      method: method ?? this.method,
      channel: channel ?? this.channel,
      last4: last4 ?? this.last4,
      payee: payee ?? this.payee,
      toPerson: toPerson ?? this.toPerson,
      reference: reference ?? this.reference,
      accountId: accountId ?? this.accountId,
      categoryId: categoryId ?? this.categoryId,
      status: status ?? this.status,
      transactionId: transactionId ?? this.transactionId,
      batch: batch ?? this.batch,
      settledWith: settledWith ?? this.settledWith,
      lentAt: lentAt ?? this.lentAt,
      ownTransferTo: ownTransferTo ?? this.ownTransferTo,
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
    if (identity.present) {
      map['identity'] = Variable<String>(identity.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (senderCode.present) {
      map['sender_code'] = Variable<String>(senderCode.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (receivedAt.present) {
      map['received_at'] = Variable<int>(receivedAt.value);
    }
    if (occurredAt.present) {
      map['occurred_at'] = Variable<int>(occurredAt.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (amountPaise.present) {
      map['amount_paise'] = Variable<int>(amountPaise.value);
    }
    if (method.present) {
      map['method'] = Variable<String>(method.value);
    }
    if (channel.present) {
      map['channel'] = Variable<String>(channel.value);
    }
    if (last4.present) {
      map['last4'] = Variable<String>(last4.value);
    }
    if (payee.present) {
      map['payee'] = Variable<String>(payee.value);
    }
    if (toPerson.present) {
      map['to_person'] = Variable<bool>(toPerson.value);
    }
    if (reference.present) {
      map['reference'] = Variable<String>(reference.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (transactionId.present) {
      map['transaction_id'] = Variable<String>(transactionId.value);
    }
    if (batch.present) {
      map['batch'] = Variable<String>(batch.value);
    }
    if (settledWith.present) {
      map['settled_with'] = Variable<String>(settledWith.value);
    }
    if (lentAt.present) {
      map['lent_at'] = Variable<int>(lentAt.value);
    }
    if (ownTransferTo.present) {
      map['own_transfer_to'] = Variable<String>(ownTransferTo.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CaptureDraftsCompanion(')
          ..write('id: $id, ')
          ..write('identity: $identity, ')
          ..write('source: $source, ')
          ..write('senderCode: $senderCode, ')
          ..write('body: $body, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('kind: $kind, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('method: $method, ')
          ..write('channel: $channel, ')
          ..write('last4: $last4, ')
          ..write('payee: $payee, ')
          ..write('toPerson: $toPerson, ')
          ..write('reference: $reference, ')
          ..write('accountId: $accountId, ')
          ..write('categoryId: $categoryId, ')
          ..write('status: $status, ')
          ..write('transactionId: $transactionId, ')
          ..write('batch: $batch, ')
          ..write('settledWith: $settledWith, ')
          ..write('lentAt: $lentAt, ')
          ..write('ownTransferTo: $ownTransferTo, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TransactionSourcesTable extends TransactionSources with TableInfo<$TransactionSourcesTable, TransactionSource> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransactionSourcesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _draftIdMeta = const VerificationMeta('draftId');
  @override
  late final GeneratedColumn<String> draftId = GeneratedColumn<String>(
    'draft_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES capture_drafts (id)'),
  );
  static const VerificationMeta _transactionIdMeta = const VerificationMeta('transactionId');
  @override
  late final GeneratedColumn<String> transactionId = GeneratedColumn<String>(
    'transaction_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  @override
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
    'role',
    aliasedName,
    false,
    check: () => role.isIn(const ['primary', 'pair_debit', 'pair_credit', 'evidence']),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [draftId, transactionId, role, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transaction_sources';
  @override
  VerificationContext validateIntegrity(Insertable<TransactionSource> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('draft_id')) {
      context.handle(_draftIdMeta, draftId.isAcceptableOrUnknown(data['draft_id']!, _draftIdMeta));
    } else if (isInserting) {
      context.missing(_draftIdMeta);
    }
    if (data.containsKey('transaction_id')) {
      context.handle(
        _transactionIdMeta,
        transactionId.isAcceptableOrUnknown(data['transaction_id']!, _transactionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_transactionIdMeta);
    }
    if (data.containsKey('role')) {
      context.handle(_roleMeta, role.isAcceptableOrUnknown(data['role']!, _roleMeta));
    } else if (isInserting) {
      context.missing(_roleMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {draftId};
  @override
  TransactionSource map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TransactionSource(
      draftId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}draft_id'])!,
      transactionId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}transaction_id'])!,
      role: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}role'])!,
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $TransactionSourcesTable createAlias(String alias) {
    return $TransactionSourcesTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class TransactionSource extends DataClass implements Insertable<TransactionSource> {
  final String draftId;
  final String transactionId;
  final String role;
  final int createdAt;
  const TransactionSource({
    required this.draftId,
    required this.transactionId,
    required this.role,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['draft_id'] = Variable<String>(draftId);
    map['transaction_id'] = Variable<String>(transactionId);
    map['role'] = Variable<String>(role);
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  TransactionSourcesCompanion toCompanion(bool nullToAbsent) {
    return TransactionSourcesCompanion(
      draftId: Value(draftId),
      transactionId: Value(transactionId),
      role: Value(role),
      createdAt: Value(createdAt),
    );
  }

  factory TransactionSource.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TransactionSource(
      draftId: serializer.fromJson<String>(json['draftId']),
      transactionId: serializer.fromJson<String>(json['transactionId']),
      role: serializer.fromJson<String>(json['role']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'draftId': serializer.toJson<String>(draftId),
      'transactionId': serializer.toJson<String>(transactionId),
      'role': serializer.toJson<String>(role),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  TransactionSource copyWith({String? draftId, String? transactionId, String? role, int? createdAt}) =>
      TransactionSource(
        draftId: draftId ?? this.draftId,
        transactionId: transactionId ?? this.transactionId,
        role: role ?? this.role,
        createdAt: createdAt ?? this.createdAt,
      );
  TransactionSource copyWithCompanion(TransactionSourcesCompanion data) {
    return TransactionSource(
      draftId: data.draftId.present ? data.draftId.value : this.draftId,
      transactionId: data.transactionId.present ? data.transactionId.value : this.transactionId,
      role: data.role.present ? data.role.value : this.role,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TransactionSource(')
          ..write('draftId: $draftId, ')
          ..write('transactionId: $transactionId, ')
          ..write('role: $role, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(draftId, transactionId, role, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TransactionSource &&
          other.draftId == this.draftId &&
          other.transactionId == this.transactionId &&
          other.role == this.role &&
          other.createdAt == this.createdAt);
}

class TransactionSourcesCompanion extends UpdateCompanion<TransactionSource> {
  final Value<String> draftId;
  final Value<String> transactionId;
  final Value<String> role;
  final Value<int> createdAt;
  final Value<int> rowid;
  const TransactionSourcesCompanion({
    this.draftId = const Value.absent(),
    this.transactionId = const Value.absent(),
    this.role = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TransactionSourcesCompanion.insert({
    required String draftId,
    required String transactionId,
    required String role,
    required int createdAt,
    this.rowid = const Value.absent(),
  }) : draftId = Value(draftId),
       transactionId = Value(transactionId),
       role = Value(role),
       createdAt = Value(createdAt);
  static Insertable<TransactionSource> custom({
    Expression<String>? draftId,
    Expression<String>? transactionId,
    Expression<String>? role,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (draftId != null) 'draft_id': draftId,
      if (transactionId != null) 'transaction_id': transactionId,
      if (role != null) 'role': role,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TransactionSourcesCompanion copyWith({
    Value<String>? draftId,
    Value<String>? transactionId,
    Value<String>? role,
    Value<int>? createdAt,
    Value<int>? rowid,
  }) {
    return TransactionSourcesCompanion(
      draftId: draftId ?? this.draftId,
      transactionId: transactionId ?? this.transactionId,
      role: role ?? this.role,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (draftId.present) {
      map['draft_id'] = Variable<String>(draftId.value);
    }
    if (transactionId.present) {
      map['transaction_id'] = Variable<String>(transactionId.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransactionSourcesCompanion(')
          ..write('draftId: $draftId, ')
          ..write('transactionId: $transactionId, ')
          ..write('role: $role, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MerchantMemoryTable extends MerchantMemory with TableInfo<$MerchantMemoryTable, MerchantMemoryData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MerchantMemoryTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _merchantKeyMeta = const VerificationMeta('merchantKey');
  @override
  late final GeneratedColumn<String> merchantKey = GeneratedColumn<String>(
    'merchant_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta('categoryId');
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [merchantKey, categoryId, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'merchant_memory';
  @override
  VerificationContext validateIntegrity(Insertable<MerchantMemoryData> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('merchant_key')) {
      context.handle(_merchantKeyMeta, merchantKey.isAcceptableOrUnknown(data['merchant_key']!, _merchantKeyMeta));
    } else if (isInserting) {
      context.missing(_merchantKeyMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(_categoryIdMeta, categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta));
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta, updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {merchantKey};
  @override
  MerchantMemoryData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MerchantMemoryData(
      merchantKey: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}merchant_key'])!,
      categoryId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}category_id'])!,
      updatedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $MerchantMemoryTable createAlias(String alias) {
    return $MerchantMemoryTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class MerchantMemoryData extends DataClass implements Insertable<MerchantMemoryData> {
  /// The shop's name in lower case with spaces tidied.
  final String merchantKey;
  final String categoryId;
  final int updatedAt;
  const MerchantMemoryData({required this.merchantKey, required this.categoryId, required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['merchant_key'] = Variable<String>(merchantKey);
    map['category_id'] = Variable<String>(categoryId);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  MerchantMemoryCompanion toCompanion(bool nullToAbsent) {
    return MerchantMemoryCompanion(
      merchantKey: Value(merchantKey),
      categoryId: Value(categoryId),
      updatedAt: Value(updatedAt),
    );
  }

  factory MerchantMemoryData.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MerchantMemoryData(
      merchantKey: serializer.fromJson<String>(json['merchantKey']),
      categoryId: serializer.fromJson<String>(json['categoryId']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'merchantKey': serializer.toJson<String>(merchantKey),
      'categoryId': serializer.toJson<String>(categoryId),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  MerchantMemoryData copyWith({String? merchantKey, String? categoryId, int? updatedAt}) => MerchantMemoryData(
    merchantKey: merchantKey ?? this.merchantKey,
    categoryId: categoryId ?? this.categoryId,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  MerchantMemoryData copyWithCompanion(MerchantMemoryCompanion data) {
    return MerchantMemoryData(
      merchantKey: data.merchantKey.present ? data.merchantKey.value : this.merchantKey,
      categoryId: data.categoryId.present ? data.categoryId.value : this.categoryId,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MerchantMemoryData(')
          ..write('merchantKey: $merchantKey, ')
          ..write('categoryId: $categoryId, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(merchantKey, categoryId, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MerchantMemoryData &&
          other.merchantKey == this.merchantKey &&
          other.categoryId == this.categoryId &&
          other.updatedAt == this.updatedAt);
}

class MerchantMemoryCompanion extends UpdateCompanion<MerchantMemoryData> {
  final Value<String> merchantKey;
  final Value<String> categoryId;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const MerchantMemoryCompanion({
    this.merchantKey = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MerchantMemoryCompanion.insert({
    required String merchantKey,
    required String categoryId,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : merchantKey = Value(merchantKey),
       categoryId = Value(categoryId),
       updatedAt = Value(updatedAt);
  static Insertable<MerchantMemoryData> custom({
    Expression<String>? merchantKey,
    Expression<String>? categoryId,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (merchantKey != null) 'merchant_key': merchantKey,
      if (categoryId != null) 'category_id': categoryId,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MerchantMemoryCompanion copyWith({
    Value<String>? merchantKey,
    Value<String>? categoryId,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return MerchantMemoryCompanion(
      merchantKey: merchantKey ?? this.merchantKey,
      categoryId: categoryId ?? this.categoryId,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (merchantKey.present) {
      map['merchant_key'] = Variable<String>(merchantKey.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MerchantMemoryCompanion(')
          ..write('merchantKey: $merchantKey, ')
          ..write('categoryId: $categoryId, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SplitPairsTable extends SplitPairs with TableInfo<$SplitPairsTable, SplitPair> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SplitPairsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _outIdMeta = const VerificationMeta('outId');
  @override
  late final GeneratedColumn<String> outId = GeneratedColumn<String>(
    'out_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES capture_drafts (id)'),
  );
  static const VerificationMeta _intoIdMeta = const VerificationMeta('intoId');
  @override
  late final GeneratedColumn<String> intoId = GeneratedColumn<String>(
    'into_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES capture_drafts (id)'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [outId, intoId, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'split_pairs';
  @override
  VerificationContext validateIntegrity(Insertable<SplitPair> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('out_id')) {
      context.handle(_outIdMeta, outId.isAcceptableOrUnknown(data['out_id']!, _outIdMeta));
    } else if (isInserting) {
      context.missing(_outIdMeta);
    }
    if (data.containsKey('into_id')) {
      context.handle(_intoIdMeta, intoId.isAcceptableOrUnknown(data['into_id']!, _intoIdMeta));
    } else if (isInserting) {
      context.missing(_intoIdMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {outId, intoId};
  @override
  SplitPair map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SplitPair(
      outId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}out_id'])!,
      intoId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}into_id'])!,
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $SplitPairsTable createAlias(String alias) {
    return $SplitPairsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class SplitPair extends DataClass implements Insertable<SplitPair> {
  final String outId;
  final String intoId;
  final int createdAt;
  const SplitPair({required this.outId, required this.intoId, required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['out_id'] = Variable<String>(outId);
    map['into_id'] = Variable<String>(intoId);
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  SplitPairsCompanion toCompanion(bool nullToAbsent) {
    return SplitPairsCompanion(outId: Value(outId), intoId: Value(intoId), createdAt: Value(createdAt));
  }

  factory SplitPair.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SplitPair(
      outId: serializer.fromJson<String>(json['outId']),
      intoId: serializer.fromJson<String>(json['intoId']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'outId': serializer.toJson<String>(outId),
      'intoId': serializer.toJson<String>(intoId),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  SplitPair copyWith({String? outId, String? intoId, int? createdAt}) =>
      SplitPair(outId: outId ?? this.outId, intoId: intoId ?? this.intoId, createdAt: createdAt ?? this.createdAt);
  SplitPair copyWithCompanion(SplitPairsCompanion data) {
    return SplitPair(
      outId: data.outId.present ? data.outId.value : this.outId,
      intoId: data.intoId.present ? data.intoId.value : this.intoId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SplitPair(')
          ..write('outId: $outId, ')
          ..write('intoId: $intoId, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(outId, intoId, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SplitPair &&
          other.outId == this.outId &&
          other.intoId == this.intoId &&
          other.createdAt == this.createdAt);
}

class SplitPairsCompanion extends UpdateCompanion<SplitPair> {
  final Value<String> outId;
  final Value<String> intoId;
  final Value<int> createdAt;
  final Value<int> rowid;
  const SplitPairsCompanion({
    this.outId = const Value.absent(),
    this.intoId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SplitPairsCompanion.insert({
    required String outId,
    required String intoId,
    required int createdAt,
    this.rowid = const Value.absent(),
  }) : outId = Value(outId),
       intoId = Value(intoId),
       createdAt = Value(createdAt);
  static Insertable<SplitPair> custom({
    Expression<String>? outId,
    Expression<String>? intoId,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (outId != null) 'out_id': outId,
      if (intoId != null) 'into_id': intoId,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SplitPairsCompanion copyWith({
    Value<String>? outId,
    Value<String>? intoId,
    Value<int>? createdAt,
    Value<int>? rowid,
  }) {
    return SplitPairsCompanion(
      outId: outId ?? this.outId,
      intoId: intoId ?? this.intoId,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (outId.present) {
      map['out_id'] = Variable<String>(outId.value);
    }
    if (intoId.present) {
      map['into_id'] = Variable<String>(intoId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SplitPairsCompanion(')
          ..write('outId: $outId, ')
          ..write('intoId: $intoId, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $IgnoredPatternsTable extends IgnoredPatterns with TableInfo<$IgnoredPatternsTable, IgnoredPattern> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $IgnoredPatternsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _patternMeta = const VerificationMeta('pattern');
  @override
  late final GeneratedColumn<String> pattern = GeneratedColumn<String>(
    'pattern',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [pattern, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'ignored_patterns';
  @override
  VerificationContext validateIntegrity(Insertable<IgnoredPattern> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('pattern')) {
      context.handle(_patternMeta, pattern.isAcceptableOrUnknown(data['pattern']!, _patternMeta));
    } else if (isInserting) {
      context.missing(_patternMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {pattern};
  @override
  IgnoredPattern map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return IgnoredPattern(
      pattern: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}pattern'])!,
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $IgnoredPatternsTable createAlias(String alias) {
    return $IgnoredPatternsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class IgnoredPattern extends DataClass implements Insertable<IgnoredPattern> {
  final String pattern;
  final int createdAt;
  const IgnoredPattern({required this.pattern, required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['pattern'] = Variable<String>(pattern);
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  IgnoredPatternsCompanion toCompanion(bool nullToAbsent) {
    return IgnoredPatternsCompanion(pattern: Value(pattern), createdAt: Value(createdAt));
  }

  factory IgnoredPattern.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return IgnoredPattern(
      pattern: serializer.fromJson<String>(json['pattern']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'pattern': serializer.toJson<String>(pattern),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  IgnoredPattern copyWith({String? pattern, int? createdAt}) =>
      IgnoredPattern(pattern: pattern ?? this.pattern, createdAt: createdAt ?? this.createdAt);
  IgnoredPattern copyWithCompanion(IgnoredPatternsCompanion data) {
    return IgnoredPattern(
      pattern: data.pattern.present ? data.pattern.value : this.pattern,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('IgnoredPattern(')
          ..write('pattern: $pattern, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(pattern, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is IgnoredPattern && other.pattern == this.pattern && other.createdAt == this.createdAt);
}

class IgnoredPatternsCompanion extends UpdateCompanion<IgnoredPattern> {
  final Value<String> pattern;
  final Value<int> createdAt;
  final Value<int> rowid;
  const IgnoredPatternsCompanion({
    this.pattern = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  IgnoredPatternsCompanion.insert({required String pattern, required int createdAt, this.rowid = const Value.absent()})
    : pattern = Value(pattern),
      createdAt = Value(createdAt);
  static Insertable<IgnoredPattern> custom({
    Expression<String>? pattern,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (pattern != null) 'pattern': pattern,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  IgnoredPatternsCompanion copyWith({Value<String>? pattern, Value<int>? createdAt, Value<int>? rowid}) {
    return IgnoredPatternsCompanion(
      pattern: pattern ?? this.pattern,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (pattern.present) {
      map['pattern'] = Variable<String>(pattern.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IgnoredPatternsCompanion(')
          ..write('pattern: $pattern, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TripsTable extends Trips with TableInfo<$TripsTable, TripRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TripsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    check: () => kind.isIn(const ['train', 'bus']),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _plannedMeta = const VerificationMeta('planned');
  @override
  late final GeneratedColumn<bool> planned = GeneratedColumn<bool>(
    'planned',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("planned" IN (0, 1))'),
  );
  static const VerificationMeta _fromPlaceMeta = const VerificationMeta('fromPlace');
  @override
  late final GeneratedColumn<String> fromPlace = GeneratedColumn<String>(
    'from_place',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _toPlaceMeta = const VerificationMeta('toPlace');
  @override
  late final GeneratedColumn<String> toPlace = GeneratedColumn<String>(
    'to_place',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _travelDateMeta = const VerificationMeta('travelDate');
  @override
  late final GeneratedColumn<String> travelDate = GeneratedColumn<String>(
    'travel_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _departMinuteMeta = const VerificationMeta('departMinute');
  @override
  late final GeneratedColumn<int> departMinute = GeneratedColumn<int>(
    'depart_minute',
    aliasedName,
    true,
    check: () => ComparableExpr(departMinute).isBetweenValues(0, 1439),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _arriveMinuteMeta = const VerificationMeta('arriveMinute');
  @override
  late final GeneratedColumn<int> arriveMinute = GeneratedColumn<int>(
    'arrive_minute',
    aliasedName,
    true,
    check: () => ComparableExpr(arriveMinute).isBetweenValues(0, 1439),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _numberMeta = const VerificationMeta('number');
  @override
  late final GeneratedColumn<String> number = GeneratedColumn<String>(
    'number',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _operatorMeta = const VerificationMeta('operator');
  @override
  late final GeneratedColumn<String> operator = GeneratedColumn<String>(
    'operator',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _travelClassMeta = const VerificationMeta('travelClass');
  @override
  late final GeneratedColumn<String> travelClass = GeneratedColumn<String>(
    'travel_class',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _coachMeta = const VerificationMeta('coach');
  @override
  late final GeneratedColumn<String> coach = GeneratedColumn<String>(
    'coach',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _seatMeta = const VerificationMeta('seat');
  @override
  late final GeneratedColumn<String> seat = GeneratedColumn<String>(
    'seat',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _berthMeta = const VerificationMeta('berth');
  @override
  late final GeneratedColumn<String> berth = GeneratedColumn<String>(
    'berth',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _referenceMeta = const VerificationMeta('reference');
  @override
  late final GeneratedColumn<String> reference = GeneratedColumn<String>(
    'reference',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bookByMeta = const VerificationMeta('bookBy');
  @override
  late final GeneratedColumn<String> bookBy = GeneratedColumn<String>(
    'book_by',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _quotaMeta = const VerificationMeta('quota');
  @override
  late final GeneratedColumn<String> quota = GeneratedColumn<String>(
    'quota',
    aliasedName,
    true,
    check: () => quota.isIn(const ['general', 'tatkal']),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tatkalClassMeta = const VerificationMeta('tatkalClass');
  @override
  late final GeneratedColumn<String> tatkalClass = GeneratedColumn<String>(
    'tatkal_class',
    aliasedName,
    true,
    check: () => tatkalClass.isIn(const ['ac', 'non_ac']),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _remindMinuteMeta = const VerificationMeta('remindMinute');
  @override
  late final GeneratedColumn<int> remindMinute = GeneratedColumn<int>(
    'remind_minute',
    aliasedName,
    true,
    check: () => ComparableExpr(remindMinute).isBetweenValues(0, 1439),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _chartPreparedMeta = const VerificationMeta('chartPrepared');
  @override
  late final GeneratedColumn<bool> chartPrepared = GeneratedColumn<bool>(
    'chart_prepared',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("chart_prepared" IN (0, 1))'),
  );
  static const VerificationMeta _boardingFromMeta = const VerificationMeta('boardingFrom');
  @override
  late final GeneratedColumn<String> boardingFrom = GeneratedColumn<String>(
    'boarding_from',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _vehicleMeta = const VerificationMeta('vehicle');
  @override
  late final GeneratedColumn<String> vehicle = GeneratedColumn<String>(
    'vehicle',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _conductorPhoneMeta = const VerificationMeta('conductorPhone');
  @override
  late final GeneratedColumn<String> conductorPhone = GeneratedColumn<String>(
    'conductor_phone',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _platformMeta = const VerificationMeta('platform');
  @override
  late final GeneratedColumn<String> platform = GeneratedColumn<String>(
    'platform',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fileIdMeta = const VerificationMeta('fileId');
  @override
  late final GeneratedColumn<String> fileId = GeneratedColumn<String>(
    'file_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fileKindMeta = const VerificationMeta('fileKind');
  @override
  late final GeneratedColumn<String> fileKind = GeneratedColumn<String>(
    'file_kind',
    aliasedName,
    true,
    check: () => fileKind.isIn(const ['pdf', 'image']),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _filePagesMeta = const VerificationMeta('filePages');
  @override
  late final GeneratedColumn<int> filePages = GeneratedColumn<int>(
    'file_pages',
    aliasedName,
    true,
    check: () => ComparableExpr(filePages).isBiggerOrEqualValue(1),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _cryptoFormatMeta = const VerificationMeta('cryptoFormat');
  @override
  late final GeneratedColumn<int> cryptoFormat = GeneratedColumn<int>(
    'crypto_format',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    kind,
    planned,
    fromPlace,
    toPlace,
    travelDate,
    departMinute,
    arriveMinute,
    number,
    operator,
    travelClass,
    coach,
    seat,
    berth,
    reference,
    bookBy,
    quota,
    tatkalClass,
    remindMinute,
    chartPrepared,
    boardingFrom,
    vehicle,
    conductorPhone,
    platform,
    fileId,
    fileKind,
    filePages,
    cryptoFormat,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'trips';
  @override
  VerificationContext validateIntegrity(Insertable<TripRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(_kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('planned')) {
      context.handle(_plannedMeta, planned.isAcceptableOrUnknown(data['planned']!, _plannedMeta));
    } else if (isInserting) {
      context.missing(_plannedMeta);
    }
    if (data.containsKey('from_place')) {
      context.handle(_fromPlaceMeta, fromPlace.isAcceptableOrUnknown(data['from_place']!, _fromPlaceMeta));
    } else if (isInserting) {
      context.missing(_fromPlaceMeta);
    }
    if (data.containsKey('to_place')) {
      context.handle(_toPlaceMeta, toPlace.isAcceptableOrUnknown(data['to_place']!, _toPlaceMeta));
    } else if (isInserting) {
      context.missing(_toPlaceMeta);
    }
    if (data.containsKey('travel_date')) {
      context.handle(_travelDateMeta, travelDate.isAcceptableOrUnknown(data['travel_date']!, _travelDateMeta));
    } else if (isInserting) {
      context.missing(_travelDateMeta);
    }
    if (data.containsKey('depart_minute')) {
      context.handle(_departMinuteMeta, departMinute.isAcceptableOrUnknown(data['depart_minute']!, _departMinuteMeta));
    }
    if (data.containsKey('arrive_minute')) {
      context.handle(_arriveMinuteMeta, arriveMinute.isAcceptableOrUnknown(data['arrive_minute']!, _arriveMinuteMeta));
    }
    if (data.containsKey('number')) {
      context.handle(_numberMeta, number.isAcceptableOrUnknown(data['number']!, _numberMeta));
    }
    if (data.containsKey('operator')) {
      context.handle(_operatorMeta, operator.isAcceptableOrUnknown(data['operator']!, _operatorMeta));
    }
    if (data.containsKey('travel_class')) {
      context.handle(_travelClassMeta, travelClass.isAcceptableOrUnknown(data['travel_class']!, _travelClassMeta));
    }
    if (data.containsKey('coach')) {
      context.handle(_coachMeta, coach.isAcceptableOrUnknown(data['coach']!, _coachMeta));
    }
    if (data.containsKey('seat')) {
      context.handle(_seatMeta, seat.isAcceptableOrUnknown(data['seat']!, _seatMeta));
    }
    if (data.containsKey('berth')) {
      context.handle(_berthMeta, berth.isAcceptableOrUnknown(data['berth']!, _berthMeta));
    }
    if (data.containsKey('reference')) {
      context.handle(_referenceMeta, reference.isAcceptableOrUnknown(data['reference']!, _referenceMeta));
    }
    if (data.containsKey('book_by')) {
      context.handle(_bookByMeta, bookBy.isAcceptableOrUnknown(data['book_by']!, _bookByMeta));
    }
    if (data.containsKey('quota')) {
      context.handle(_quotaMeta, quota.isAcceptableOrUnknown(data['quota']!, _quotaMeta));
    }
    if (data.containsKey('tatkal_class')) {
      context.handle(_tatkalClassMeta, tatkalClass.isAcceptableOrUnknown(data['tatkal_class']!, _tatkalClassMeta));
    }
    if (data.containsKey('remind_minute')) {
      context.handle(_remindMinuteMeta, remindMinute.isAcceptableOrUnknown(data['remind_minute']!, _remindMinuteMeta));
    }
    if (data.containsKey('chart_prepared')) {
      context.handle(
        _chartPreparedMeta,
        chartPrepared.isAcceptableOrUnknown(data['chart_prepared']!, _chartPreparedMeta),
      );
    }
    if (data.containsKey('boarding_from')) {
      context.handle(_boardingFromMeta, boardingFrom.isAcceptableOrUnknown(data['boarding_from']!, _boardingFromMeta));
    }
    if (data.containsKey('vehicle')) {
      context.handle(_vehicleMeta, vehicle.isAcceptableOrUnknown(data['vehicle']!, _vehicleMeta));
    }
    if (data.containsKey('conductor_phone')) {
      context.handle(
        _conductorPhoneMeta,
        conductorPhone.isAcceptableOrUnknown(data['conductor_phone']!, _conductorPhoneMeta),
      );
    }
    if (data.containsKey('platform')) {
      context.handle(_platformMeta, platform.isAcceptableOrUnknown(data['platform']!, _platformMeta));
    }
    if (data.containsKey('file_id')) {
      context.handle(_fileIdMeta, fileId.isAcceptableOrUnknown(data['file_id']!, _fileIdMeta));
    }
    if (data.containsKey('file_kind')) {
      context.handle(_fileKindMeta, fileKind.isAcceptableOrUnknown(data['file_kind']!, _fileKindMeta));
    }
    if (data.containsKey('file_pages')) {
      context.handle(_filePagesMeta, filePages.isAcceptableOrUnknown(data['file_pages']!, _filePagesMeta));
    }
    if (data.containsKey('crypto_format')) {
      context.handle(_cryptoFormatMeta, cryptoFormat.isAcceptableOrUnknown(data['crypto_format']!, _cryptoFormatMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta, updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TripRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TripRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      kind: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      planned: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}planned'])!,
      fromPlace: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}from_place'])!,
      toPlace: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}to_place'])!,
      travelDate: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}travel_date'])!,
      departMinute: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}depart_minute']),
      arriveMinute: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}arrive_minute']),
      number: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}number']),
      operator: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}operator']),
      travelClass: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}travel_class']),
      coach: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}coach']),
      seat: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}seat']),
      berth: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}berth']),
      reference: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}reference']),
      bookBy: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}book_by']),
      quota: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}quota']),
      tatkalClass: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}tatkal_class']),
      remindMinute: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}remind_minute']),
      chartPrepared: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}chart_prepared']),
      boardingFrom: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}boarding_from']),
      vehicle: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}vehicle']),
      conductorPhone: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}conductor_phone']),
      platform: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}platform']),
      fileId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}file_id']),
      fileKind: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}file_kind']),
      filePages: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}file_pages']),
      cryptoFormat: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}crypto_format']),
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $TripsTable createAlias(String alias) {
    return $TripsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class TripRow extends DataClass implements Insertable<TripRow> {
  final String id;

  /// train or bus.
  final String kind;

  /// True for a planned trip with no ticket yet (mockup T2).
  final bool planned;

  /// A station code or a bus stand, as typed.
  final String fromPlace;
  final String toPlace;

  /// The day it leaves, yyyy-mm-dd.
  final String travelDate;

  /// When it leaves, in minutes after midnight. A ticket always has one; a
  /// planned trip never does.
  final int? departMinute;

  /// When it arrives, in minutes after midnight; optional, as the railway
  /// SMS does not carry it (mockup 6b, "+ Arrival time"). It can be the next
  /// day.
  final int? arriveMinute;

  /// The train number, or the bus route.
  final String? number;

  /// The bus operator, such as TNSTC.
  final String? operator;

  /// The train's class, such as SL or 3A.
  final String? travelClass;
  final String? coach;

  /// The seat number: a bus seat, or a train's seat (chair car).
  final String? seat;

  /// A train's berth (owner, 7 Dec 2026: Berth and Seat no. apart).
  final String? berth;

  /// The PNR, or the bus ticket reference.
  final String? reference;

  /// A planned trip's book-by day, yyyy-mm-dd.
  final String? bookBy;

  /// A planned train's booking: general or tatkal.
  final String? quota;

  /// A Tatkal booking's class: ac or non_ac, as Tatkal opens at different
  /// times for each.
  final String? tatkalClass;

  /// When the book-by reminder comes, in minutes after midnight.
  final int? remindMinute;

  /// What the railway's SMS adds to a train ticket: whether the chart is
  /// prepared, and the station boarding is allowed from (Travel part 4).
  final bool? chartPrepared;
  final String? boardingFrom;

  /// What the bus's journey-day SMS adds: its number plate, the
  /// conductor's phone and the platform (Travel part 4).
  final String? vehicle;
  final String? conductorPhone;
  final String? platform;

  /// The ticket PDF or photo, kept encrypted on the phone (ADR 0010, mockup
  /// T1): its file id, pdf or image, its pages, and the crypto format it was
  /// written in. All four, or none.
  final String? fileId;
  final String? fileKind;
  final int? filePages;
  final int? cryptoFormat;

  /// UTC milliseconds.
  final int createdAt;
  final int updatedAt;
  const TripRow({
    required this.id,
    required this.kind,
    required this.planned,
    required this.fromPlace,
    required this.toPlace,
    required this.travelDate,
    this.departMinute,
    this.arriveMinute,
    this.number,
    this.operator,
    this.travelClass,
    this.coach,
    this.seat,
    this.berth,
    this.reference,
    this.bookBy,
    this.quota,
    this.tatkalClass,
    this.remindMinute,
    this.chartPrepared,
    this.boardingFrom,
    this.vehicle,
    this.conductorPhone,
    this.platform,
    this.fileId,
    this.fileKind,
    this.filePages,
    this.cryptoFormat,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['kind'] = Variable<String>(kind);
    map['planned'] = Variable<bool>(planned);
    map['from_place'] = Variable<String>(fromPlace);
    map['to_place'] = Variable<String>(toPlace);
    map['travel_date'] = Variable<String>(travelDate);
    if (!nullToAbsent || departMinute != null) {
      map['depart_minute'] = Variable<int>(departMinute);
    }
    if (!nullToAbsent || arriveMinute != null) {
      map['arrive_minute'] = Variable<int>(arriveMinute);
    }
    if (!nullToAbsent || number != null) {
      map['number'] = Variable<String>(number);
    }
    if (!nullToAbsent || operator != null) {
      map['operator'] = Variable<String>(operator);
    }
    if (!nullToAbsent || travelClass != null) {
      map['travel_class'] = Variable<String>(travelClass);
    }
    if (!nullToAbsent || coach != null) {
      map['coach'] = Variable<String>(coach);
    }
    if (!nullToAbsent || seat != null) {
      map['seat'] = Variable<String>(seat);
    }
    if (!nullToAbsent || berth != null) {
      map['berth'] = Variable<String>(berth);
    }
    if (!nullToAbsent || reference != null) {
      map['reference'] = Variable<String>(reference);
    }
    if (!nullToAbsent || bookBy != null) {
      map['book_by'] = Variable<String>(bookBy);
    }
    if (!nullToAbsent || quota != null) {
      map['quota'] = Variable<String>(quota);
    }
    if (!nullToAbsent || tatkalClass != null) {
      map['tatkal_class'] = Variable<String>(tatkalClass);
    }
    if (!nullToAbsent || remindMinute != null) {
      map['remind_minute'] = Variable<int>(remindMinute);
    }
    if (!nullToAbsent || chartPrepared != null) {
      map['chart_prepared'] = Variable<bool>(chartPrepared);
    }
    if (!nullToAbsent || boardingFrom != null) {
      map['boarding_from'] = Variable<String>(boardingFrom);
    }
    if (!nullToAbsent || vehicle != null) {
      map['vehicle'] = Variable<String>(vehicle);
    }
    if (!nullToAbsent || conductorPhone != null) {
      map['conductor_phone'] = Variable<String>(conductorPhone);
    }
    if (!nullToAbsent || platform != null) {
      map['platform'] = Variable<String>(platform);
    }
    if (!nullToAbsent || fileId != null) {
      map['file_id'] = Variable<String>(fileId);
    }
    if (!nullToAbsent || fileKind != null) {
      map['file_kind'] = Variable<String>(fileKind);
    }
    if (!nullToAbsent || filePages != null) {
      map['file_pages'] = Variable<int>(filePages);
    }
    if (!nullToAbsent || cryptoFormat != null) {
      map['crypto_format'] = Variable<int>(cryptoFormat);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  TripsCompanion toCompanion(bool nullToAbsent) {
    return TripsCompanion(
      id: Value(id),
      kind: Value(kind),
      planned: Value(planned),
      fromPlace: Value(fromPlace),
      toPlace: Value(toPlace),
      travelDate: Value(travelDate),
      departMinute: departMinute == null && nullToAbsent ? const Value.absent() : Value(departMinute),
      arriveMinute: arriveMinute == null && nullToAbsent ? const Value.absent() : Value(arriveMinute),
      number: number == null && nullToAbsent ? const Value.absent() : Value(number),
      operator: operator == null && nullToAbsent ? const Value.absent() : Value(operator),
      travelClass: travelClass == null && nullToAbsent ? const Value.absent() : Value(travelClass),
      coach: coach == null && nullToAbsent ? const Value.absent() : Value(coach),
      seat: seat == null && nullToAbsent ? const Value.absent() : Value(seat),
      berth: berth == null && nullToAbsent ? const Value.absent() : Value(berth),
      reference: reference == null && nullToAbsent ? const Value.absent() : Value(reference),
      bookBy: bookBy == null && nullToAbsent ? const Value.absent() : Value(bookBy),
      quota: quota == null && nullToAbsent ? const Value.absent() : Value(quota),
      tatkalClass: tatkalClass == null && nullToAbsent ? const Value.absent() : Value(tatkalClass),
      remindMinute: remindMinute == null && nullToAbsent ? const Value.absent() : Value(remindMinute),
      chartPrepared: chartPrepared == null && nullToAbsent ? const Value.absent() : Value(chartPrepared),
      boardingFrom: boardingFrom == null && nullToAbsent ? const Value.absent() : Value(boardingFrom),
      vehicle: vehicle == null && nullToAbsent ? const Value.absent() : Value(vehicle),
      conductorPhone: conductorPhone == null && nullToAbsent ? const Value.absent() : Value(conductorPhone),
      platform: platform == null && nullToAbsent ? const Value.absent() : Value(platform),
      fileId: fileId == null && nullToAbsent ? const Value.absent() : Value(fileId),
      fileKind: fileKind == null && nullToAbsent ? const Value.absent() : Value(fileKind),
      filePages: filePages == null && nullToAbsent ? const Value.absent() : Value(filePages),
      cryptoFormat: cryptoFormat == null && nullToAbsent ? const Value.absent() : Value(cryptoFormat),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory TripRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TripRow(
      id: serializer.fromJson<String>(json['id']),
      kind: serializer.fromJson<String>(json['kind']),
      planned: serializer.fromJson<bool>(json['planned']),
      fromPlace: serializer.fromJson<String>(json['fromPlace']),
      toPlace: serializer.fromJson<String>(json['toPlace']),
      travelDate: serializer.fromJson<String>(json['travelDate']),
      departMinute: serializer.fromJson<int?>(json['departMinute']),
      arriveMinute: serializer.fromJson<int?>(json['arriveMinute']),
      number: serializer.fromJson<String?>(json['number']),
      operator: serializer.fromJson<String?>(json['operator']),
      travelClass: serializer.fromJson<String?>(json['travelClass']),
      coach: serializer.fromJson<String?>(json['coach']),
      seat: serializer.fromJson<String?>(json['seat']),
      berth: serializer.fromJson<String?>(json['berth']),
      reference: serializer.fromJson<String?>(json['reference']),
      bookBy: serializer.fromJson<String?>(json['bookBy']),
      quota: serializer.fromJson<String?>(json['quota']),
      tatkalClass: serializer.fromJson<String?>(json['tatkalClass']),
      remindMinute: serializer.fromJson<int?>(json['remindMinute']),
      chartPrepared: serializer.fromJson<bool?>(json['chartPrepared']),
      boardingFrom: serializer.fromJson<String?>(json['boardingFrom']),
      vehicle: serializer.fromJson<String?>(json['vehicle']),
      conductorPhone: serializer.fromJson<String?>(json['conductorPhone']),
      platform: serializer.fromJson<String?>(json['platform']),
      fileId: serializer.fromJson<String?>(json['fileId']),
      fileKind: serializer.fromJson<String?>(json['fileKind']),
      filePages: serializer.fromJson<int?>(json['filePages']),
      cryptoFormat: serializer.fromJson<int?>(json['cryptoFormat']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'kind': serializer.toJson<String>(kind),
      'planned': serializer.toJson<bool>(planned),
      'fromPlace': serializer.toJson<String>(fromPlace),
      'toPlace': serializer.toJson<String>(toPlace),
      'travelDate': serializer.toJson<String>(travelDate),
      'departMinute': serializer.toJson<int?>(departMinute),
      'arriveMinute': serializer.toJson<int?>(arriveMinute),
      'number': serializer.toJson<String?>(number),
      'operator': serializer.toJson<String?>(operator),
      'travelClass': serializer.toJson<String?>(travelClass),
      'coach': serializer.toJson<String?>(coach),
      'seat': serializer.toJson<String?>(seat),
      'berth': serializer.toJson<String?>(berth),
      'reference': serializer.toJson<String?>(reference),
      'bookBy': serializer.toJson<String?>(bookBy),
      'quota': serializer.toJson<String?>(quota),
      'tatkalClass': serializer.toJson<String?>(tatkalClass),
      'remindMinute': serializer.toJson<int?>(remindMinute),
      'chartPrepared': serializer.toJson<bool?>(chartPrepared),
      'boardingFrom': serializer.toJson<String?>(boardingFrom),
      'vehicle': serializer.toJson<String?>(vehicle),
      'conductorPhone': serializer.toJson<String?>(conductorPhone),
      'platform': serializer.toJson<String?>(platform),
      'fileId': serializer.toJson<String?>(fileId),
      'fileKind': serializer.toJson<String?>(fileKind),
      'filePages': serializer.toJson<int?>(filePages),
      'cryptoFormat': serializer.toJson<int?>(cryptoFormat),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  TripRow copyWith({
    String? id,
    String? kind,
    bool? planned,
    String? fromPlace,
    String? toPlace,
    String? travelDate,
    Value<int?> departMinute = const Value.absent(),
    Value<int?> arriveMinute = const Value.absent(),
    Value<String?> number = const Value.absent(),
    Value<String?> operator = const Value.absent(),
    Value<String?> travelClass = const Value.absent(),
    Value<String?> coach = const Value.absent(),
    Value<String?> seat = const Value.absent(),
    Value<String?> berth = const Value.absent(),
    Value<String?> reference = const Value.absent(),
    Value<String?> bookBy = const Value.absent(),
    Value<String?> quota = const Value.absent(),
    Value<String?> tatkalClass = const Value.absent(),
    Value<int?> remindMinute = const Value.absent(),
    Value<bool?> chartPrepared = const Value.absent(),
    Value<String?> boardingFrom = const Value.absent(),
    Value<String?> vehicle = const Value.absent(),
    Value<String?> conductorPhone = const Value.absent(),
    Value<String?> platform = const Value.absent(),
    Value<String?> fileId = const Value.absent(),
    Value<String?> fileKind = const Value.absent(),
    Value<int?> filePages = const Value.absent(),
    Value<int?> cryptoFormat = const Value.absent(),
    int? createdAt,
    int? updatedAt,
  }) => TripRow(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    planned: planned ?? this.planned,
    fromPlace: fromPlace ?? this.fromPlace,
    toPlace: toPlace ?? this.toPlace,
    travelDate: travelDate ?? this.travelDate,
    departMinute: departMinute.present ? departMinute.value : this.departMinute,
    arriveMinute: arriveMinute.present ? arriveMinute.value : this.arriveMinute,
    number: number.present ? number.value : this.number,
    operator: operator.present ? operator.value : this.operator,
    travelClass: travelClass.present ? travelClass.value : this.travelClass,
    coach: coach.present ? coach.value : this.coach,
    seat: seat.present ? seat.value : this.seat,
    berth: berth.present ? berth.value : this.berth,
    reference: reference.present ? reference.value : this.reference,
    bookBy: bookBy.present ? bookBy.value : this.bookBy,
    quota: quota.present ? quota.value : this.quota,
    tatkalClass: tatkalClass.present ? tatkalClass.value : this.tatkalClass,
    remindMinute: remindMinute.present ? remindMinute.value : this.remindMinute,
    chartPrepared: chartPrepared.present ? chartPrepared.value : this.chartPrepared,
    boardingFrom: boardingFrom.present ? boardingFrom.value : this.boardingFrom,
    vehicle: vehicle.present ? vehicle.value : this.vehicle,
    conductorPhone: conductorPhone.present ? conductorPhone.value : this.conductorPhone,
    platform: platform.present ? platform.value : this.platform,
    fileId: fileId.present ? fileId.value : this.fileId,
    fileKind: fileKind.present ? fileKind.value : this.fileKind,
    filePages: filePages.present ? filePages.value : this.filePages,
    cryptoFormat: cryptoFormat.present ? cryptoFormat.value : this.cryptoFormat,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  TripRow copyWithCompanion(TripsCompanion data) {
    return TripRow(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      planned: data.planned.present ? data.planned.value : this.planned,
      fromPlace: data.fromPlace.present ? data.fromPlace.value : this.fromPlace,
      toPlace: data.toPlace.present ? data.toPlace.value : this.toPlace,
      travelDate: data.travelDate.present ? data.travelDate.value : this.travelDate,
      departMinute: data.departMinute.present ? data.departMinute.value : this.departMinute,
      arriveMinute: data.arriveMinute.present ? data.arriveMinute.value : this.arriveMinute,
      number: data.number.present ? data.number.value : this.number,
      operator: data.operator.present ? data.operator.value : this.operator,
      travelClass: data.travelClass.present ? data.travelClass.value : this.travelClass,
      coach: data.coach.present ? data.coach.value : this.coach,
      seat: data.seat.present ? data.seat.value : this.seat,
      berth: data.berth.present ? data.berth.value : this.berth,
      reference: data.reference.present ? data.reference.value : this.reference,
      bookBy: data.bookBy.present ? data.bookBy.value : this.bookBy,
      quota: data.quota.present ? data.quota.value : this.quota,
      tatkalClass: data.tatkalClass.present ? data.tatkalClass.value : this.tatkalClass,
      remindMinute: data.remindMinute.present ? data.remindMinute.value : this.remindMinute,
      chartPrepared: data.chartPrepared.present ? data.chartPrepared.value : this.chartPrepared,
      boardingFrom: data.boardingFrom.present ? data.boardingFrom.value : this.boardingFrom,
      vehicle: data.vehicle.present ? data.vehicle.value : this.vehicle,
      conductorPhone: data.conductorPhone.present ? data.conductorPhone.value : this.conductorPhone,
      platform: data.platform.present ? data.platform.value : this.platform,
      fileId: data.fileId.present ? data.fileId.value : this.fileId,
      fileKind: data.fileKind.present ? data.fileKind.value : this.fileKind,
      filePages: data.filePages.present ? data.filePages.value : this.filePages,
      cryptoFormat: data.cryptoFormat.present ? data.cryptoFormat.value : this.cryptoFormat,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TripRow(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('planned: $planned, ')
          ..write('fromPlace: $fromPlace, ')
          ..write('toPlace: $toPlace, ')
          ..write('travelDate: $travelDate, ')
          ..write('departMinute: $departMinute, ')
          ..write('arriveMinute: $arriveMinute, ')
          ..write('number: $number, ')
          ..write('operator: $operator, ')
          ..write('travelClass: $travelClass, ')
          ..write('coach: $coach, ')
          ..write('seat: $seat, ')
          ..write('berth: $berth, ')
          ..write('reference: $reference, ')
          ..write('bookBy: $bookBy, ')
          ..write('quota: $quota, ')
          ..write('tatkalClass: $tatkalClass, ')
          ..write('remindMinute: $remindMinute, ')
          ..write('chartPrepared: $chartPrepared, ')
          ..write('boardingFrom: $boardingFrom, ')
          ..write('vehicle: $vehicle, ')
          ..write('conductorPhone: $conductorPhone, ')
          ..write('platform: $platform, ')
          ..write('fileId: $fileId, ')
          ..write('fileKind: $fileKind, ')
          ..write('filePages: $filePages, ')
          ..write('cryptoFormat: $cryptoFormat, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    kind,
    planned,
    fromPlace,
    toPlace,
    travelDate,
    departMinute,
    arriveMinute,
    number,
    operator,
    travelClass,
    coach,
    seat,
    berth,
    reference,
    bookBy,
    quota,
    tatkalClass,
    remindMinute,
    chartPrepared,
    boardingFrom,
    vehicle,
    conductorPhone,
    platform,
    fileId,
    fileKind,
    filePages,
    cryptoFormat,
    createdAt,
    updatedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TripRow &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.planned == this.planned &&
          other.fromPlace == this.fromPlace &&
          other.toPlace == this.toPlace &&
          other.travelDate == this.travelDate &&
          other.departMinute == this.departMinute &&
          other.arriveMinute == this.arriveMinute &&
          other.number == this.number &&
          other.operator == this.operator &&
          other.travelClass == this.travelClass &&
          other.coach == this.coach &&
          other.seat == this.seat &&
          other.berth == this.berth &&
          other.reference == this.reference &&
          other.bookBy == this.bookBy &&
          other.quota == this.quota &&
          other.tatkalClass == this.tatkalClass &&
          other.remindMinute == this.remindMinute &&
          other.chartPrepared == this.chartPrepared &&
          other.boardingFrom == this.boardingFrom &&
          other.vehicle == this.vehicle &&
          other.conductorPhone == this.conductorPhone &&
          other.platform == this.platform &&
          other.fileId == this.fileId &&
          other.fileKind == this.fileKind &&
          other.filePages == this.filePages &&
          other.cryptoFormat == this.cryptoFormat &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class TripsCompanion extends UpdateCompanion<TripRow> {
  final Value<String> id;
  final Value<String> kind;
  final Value<bool> planned;
  final Value<String> fromPlace;
  final Value<String> toPlace;
  final Value<String> travelDate;
  final Value<int?> departMinute;
  final Value<int?> arriveMinute;
  final Value<String?> number;
  final Value<String?> operator;
  final Value<String?> travelClass;
  final Value<String?> coach;
  final Value<String?> seat;
  final Value<String?> berth;
  final Value<String?> reference;
  final Value<String?> bookBy;
  final Value<String?> quota;
  final Value<String?> tatkalClass;
  final Value<int?> remindMinute;
  final Value<bool?> chartPrepared;
  final Value<String?> boardingFrom;
  final Value<String?> vehicle;
  final Value<String?> conductorPhone;
  final Value<String?> platform;
  final Value<String?> fileId;
  final Value<String?> fileKind;
  final Value<int?> filePages;
  final Value<int?> cryptoFormat;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const TripsCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.planned = const Value.absent(),
    this.fromPlace = const Value.absent(),
    this.toPlace = const Value.absent(),
    this.travelDate = const Value.absent(),
    this.departMinute = const Value.absent(),
    this.arriveMinute = const Value.absent(),
    this.number = const Value.absent(),
    this.operator = const Value.absent(),
    this.travelClass = const Value.absent(),
    this.coach = const Value.absent(),
    this.seat = const Value.absent(),
    this.berth = const Value.absent(),
    this.reference = const Value.absent(),
    this.bookBy = const Value.absent(),
    this.quota = const Value.absent(),
    this.tatkalClass = const Value.absent(),
    this.remindMinute = const Value.absent(),
    this.chartPrepared = const Value.absent(),
    this.boardingFrom = const Value.absent(),
    this.vehicle = const Value.absent(),
    this.conductorPhone = const Value.absent(),
    this.platform = const Value.absent(),
    this.fileId = const Value.absent(),
    this.fileKind = const Value.absent(),
    this.filePages = const Value.absent(),
    this.cryptoFormat = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TripsCompanion.insert({
    required String id,
    required String kind,
    required bool planned,
    required String fromPlace,
    required String toPlace,
    required String travelDate,
    this.departMinute = const Value.absent(),
    this.arriveMinute = const Value.absent(),
    this.number = const Value.absent(),
    this.operator = const Value.absent(),
    this.travelClass = const Value.absent(),
    this.coach = const Value.absent(),
    this.seat = const Value.absent(),
    this.berth = const Value.absent(),
    this.reference = const Value.absent(),
    this.bookBy = const Value.absent(),
    this.quota = const Value.absent(),
    this.tatkalClass = const Value.absent(),
    this.remindMinute = const Value.absent(),
    this.chartPrepared = const Value.absent(),
    this.boardingFrom = const Value.absent(),
    this.vehicle = const Value.absent(),
    this.conductorPhone = const Value.absent(),
    this.platform = const Value.absent(),
    this.fileId = const Value.absent(),
    this.fileKind = const Value.absent(),
    this.filePages = const Value.absent(),
    this.cryptoFormat = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       kind = Value(kind),
       planned = Value(planned),
       fromPlace = Value(fromPlace),
       toPlace = Value(toPlace),
       travelDate = Value(travelDate),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<TripRow> custom({
    Expression<String>? id,
    Expression<String>? kind,
    Expression<bool>? planned,
    Expression<String>? fromPlace,
    Expression<String>? toPlace,
    Expression<String>? travelDate,
    Expression<int>? departMinute,
    Expression<int>? arriveMinute,
    Expression<String>? number,
    Expression<String>? operator,
    Expression<String>? travelClass,
    Expression<String>? coach,
    Expression<String>? seat,
    Expression<String>? berth,
    Expression<String>? reference,
    Expression<String>? bookBy,
    Expression<String>? quota,
    Expression<String>? tatkalClass,
    Expression<int>? remindMinute,
    Expression<bool>? chartPrepared,
    Expression<String>? boardingFrom,
    Expression<String>? vehicle,
    Expression<String>? conductorPhone,
    Expression<String>? platform,
    Expression<String>? fileId,
    Expression<String>? fileKind,
    Expression<int>? filePages,
    Expression<int>? cryptoFormat,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (planned != null) 'planned': planned,
      if (fromPlace != null) 'from_place': fromPlace,
      if (toPlace != null) 'to_place': toPlace,
      if (travelDate != null) 'travel_date': travelDate,
      if (departMinute != null) 'depart_minute': departMinute,
      if (arriveMinute != null) 'arrive_minute': arriveMinute,
      if (number != null) 'number': number,
      if (operator != null) 'operator': operator,
      if (travelClass != null) 'travel_class': travelClass,
      if (coach != null) 'coach': coach,
      if (seat != null) 'seat': seat,
      if (berth != null) 'berth': berth,
      if (reference != null) 'reference': reference,
      if (bookBy != null) 'book_by': bookBy,
      if (quota != null) 'quota': quota,
      if (tatkalClass != null) 'tatkal_class': tatkalClass,
      if (remindMinute != null) 'remind_minute': remindMinute,
      if (chartPrepared != null) 'chart_prepared': chartPrepared,
      if (boardingFrom != null) 'boarding_from': boardingFrom,
      if (vehicle != null) 'vehicle': vehicle,
      if (conductorPhone != null) 'conductor_phone': conductorPhone,
      if (platform != null) 'platform': platform,
      if (fileId != null) 'file_id': fileId,
      if (fileKind != null) 'file_kind': fileKind,
      if (filePages != null) 'file_pages': filePages,
      if (cryptoFormat != null) 'crypto_format': cryptoFormat,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TripsCompanion copyWith({
    Value<String>? id,
    Value<String>? kind,
    Value<bool>? planned,
    Value<String>? fromPlace,
    Value<String>? toPlace,
    Value<String>? travelDate,
    Value<int?>? departMinute,
    Value<int?>? arriveMinute,
    Value<String?>? number,
    Value<String?>? operator,
    Value<String?>? travelClass,
    Value<String?>? coach,
    Value<String?>? seat,
    Value<String?>? berth,
    Value<String?>? reference,
    Value<String?>? bookBy,
    Value<String?>? quota,
    Value<String?>? tatkalClass,
    Value<int?>? remindMinute,
    Value<bool?>? chartPrepared,
    Value<String?>? boardingFrom,
    Value<String?>? vehicle,
    Value<String?>? conductorPhone,
    Value<String?>? platform,
    Value<String?>? fileId,
    Value<String?>? fileKind,
    Value<int?>? filePages,
    Value<int?>? cryptoFormat,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return TripsCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      planned: planned ?? this.planned,
      fromPlace: fromPlace ?? this.fromPlace,
      toPlace: toPlace ?? this.toPlace,
      travelDate: travelDate ?? this.travelDate,
      departMinute: departMinute ?? this.departMinute,
      arriveMinute: arriveMinute ?? this.arriveMinute,
      number: number ?? this.number,
      operator: operator ?? this.operator,
      travelClass: travelClass ?? this.travelClass,
      coach: coach ?? this.coach,
      seat: seat ?? this.seat,
      berth: berth ?? this.berth,
      reference: reference ?? this.reference,
      bookBy: bookBy ?? this.bookBy,
      quota: quota ?? this.quota,
      tatkalClass: tatkalClass ?? this.tatkalClass,
      remindMinute: remindMinute ?? this.remindMinute,
      chartPrepared: chartPrepared ?? this.chartPrepared,
      boardingFrom: boardingFrom ?? this.boardingFrom,
      vehicle: vehicle ?? this.vehicle,
      conductorPhone: conductorPhone ?? this.conductorPhone,
      platform: platform ?? this.platform,
      fileId: fileId ?? this.fileId,
      fileKind: fileKind ?? this.fileKind,
      filePages: filePages ?? this.filePages,
      cryptoFormat: cryptoFormat ?? this.cryptoFormat,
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
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (planned.present) {
      map['planned'] = Variable<bool>(planned.value);
    }
    if (fromPlace.present) {
      map['from_place'] = Variable<String>(fromPlace.value);
    }
    if (toPlace.present) {
      map['to_place'] = Variable<String>(toPlace.value);
    }
    if (travelDate.present) {
      map['travel_date'] = Variable<String>(travelDate.value);
    }
    if (departMinute.present) {
      map['depart_minute'] = Variable<int>(departMinute.value);
    }
    if (arriveMinute.present) {
      map['arrive_minute'] = Variable<int>(arriveMinute.value);
    }
    if (number.present) {
      map['number'] = Variable<String>(number.value);
    }
    if (operator.present) {
      map['operator'] = Variable<String>(operator.value);
    }
    if (travelClass.present) {
      map['travel_class'] = Variable<String>(travelClass.value);
    }
    if (coach.present) {
      map['coach'] = Variable<String>(coach.value);
    }
    if (seat.present) {
      map['seat'] = Variable<String>(seat.value);
    }
    if (berth.present) {
      map['berth'] = Variable<String>(berth.value);
    }
    if (reference.present) {
      map['reference'] = Variable<String>(reference.value);
    }
    if (bookBy.present) {
      map['book_by'] = Variable<String>(bookBy.value);
    }
    if (quota.present) {
      map['quota'] = Variable<String>(quota.value);
    }
    if (tatkalClass.present) {
      map['tatkal_class'] = Variable<String>(tatkalClass.value);
    }
    if (remindMinute.present) {
      map['remind_minute'] = Variable<int>(remindMinute.value);
    }
    if (chartPrepared.present) {
      map['chart_prepared'] = Variable<bool>(chartPrepared.value);
    }
    if (boardingFrom.present) {
      map['boarding_from'] = Variable<String>(boardingFrom.value);
    }
    if (vehicle.present) {
      map['vehicle'] = Variable<String>(vehicle.value);
    }
    if (conductorPhone.present) {
      map['conductor_phone'] = Variable<String>(conductorPhone.value);
    }
    if (platform.present) {
      map['platform'] = Variable<String>(platform.value);
    }
    if (fileId.present) {
      map['file_id'] = Variable<String>(fileId.value);
    }
    if (fileKind.present) {
      map['file_kind'] = Variable<String>(fileKind.value);
    }
    if (filePages.present) {
      map['file_pages'] = Variable<int>(filePages.value);
    }
    if (cryptoFormat.present) {
      map['crypto_format'] = Variable<int>(cryptoFormat.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TripsCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('planned: $planned, ')
          ..write('fromPlace: $fromPlace, ')
          ..write('toPlace: $toPlace, ')
          ..write('travelDate: $travelDate, ')
          ..write('departMinute: $departMinute, ')
          ..write('arriveMinute: $arriveMinute, ')
          ..write('number: $number, ')
          ..write('operator: $operator, ')
          ..write('travelClass: $travelClass, ')
          ..write('coach: $coach, ')
          ..write('seat: $seat, ')
          ..write('berth: $berth, ')
          ..write('reference: $reference, ')
          ..write('bookBy: $bookBy, ')
          ..write('quota: $quota, ')
          ..write('tatkalClass: $tatkalClass, ')
          ..write('remindMinute: $remindMinute, ')
          ..write('chartPrepared: $chartPrepared, ')
          ..write('boardingFrom: $boardingFrom, ')
          ..write('vehicle: $vehicle, ')
          ..write('conductorPhone: $conductorPhone, ')
          ..write('platform: $platform, ')
          ..write('fileId: $fileId, ')
          ..write('fileKind: $fileKind, ')
          ..write('filePages: $filePages, ')
          ..write('cryptoFormat: $cryptoFormat, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TicketDraftsTable extends TicketDrafts with TableInfo<$TicketDraftsTable, TicketDraftRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TicketDraftsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _identityMeta = const VerificationMeta('identity');
  @override
  late final GeneratedColumn<String> identity = GeneratedColumn<String>(
    'identity',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    check: () => source.isIn(const ['sms', 'paste']),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _senderCodeMeta = const VerificationMeta('senderCode');
  @override
  late final GeneratedColumn<String> senderCode = GeneratedColumn<String>(
    'sender_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _receivedAtMeta = const VerificationMeta('receivedAt');
  @override
  late final GeneratedColumn<int> receivedAt = GeneratedColumn<int>(
    'received_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    check: () => kind.isIn(const ['train', 'bus']),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _referenceMeta = const VerificationMeta('reference');
  @override
  late final GeneratedColumn<String> reference = GeneratedColumn<String>(
    'reference',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _travelDateMeta = const VerificationMeta('travelDate');
  @override
  late final GeneratedColumn<String> travelDate = GeneratedColumn<String>(
    'travel_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _departMinuteMeta = const VerificationMeta('departMinute');
  @override
  late final GeneratedColumn<int> departMinute = GeneratedColumn<int>(
    'depart_minute',
    aliasedName,
    true,
    check: () => ComparableExpr(departMinute).isBetweenValues(0, 1439),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _trainNumberMeta = const VerificationMeta('trainNumber');
  @override
  late final GeneratedColumn<String> trainNumber = GeneratedColumn<String>(
    'train_number',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fromPlaceMeta = const VerificationMeta('fromPlace');
  @override
  late final GeneratedColumn<String> fromPlace = GeneratedColumn<String>(
    'from_place',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _toPlaceMeta = const VerificationMeta('toPlace');
  @override
  late final GeneratedColumn<String> toPlace = GeneratedColumn<String>(
    'to_place',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _travelClassMeta = const VerificationMeta('travelClass');
  @override
  late final GeneratedColumn<String> travelClass = GeneratedColumn<String>(
    'travel_class',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _coachMeta = const VerificationMeta('coach');
  @override
  late final GeneratedColumn<String> coach = GeneratedColumn<String>(
    'coach',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _seatMeta = const VerificationMeta('seat');
  @override
  late final GeneratedColumn<String> seat = GeneratedColumn<String>(
    'seat',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _berthMeta = const VerificationMeta('berth');
  @override
  late final GeneratedColumn<String> berth = GeneratedColumn<String>(
    'berth',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _seatStatusMeta = const VerificationMeta('seatStatus');
  @override
  late final GeneratedColumn<String> seatStatus = GeneratedColumn<String>(
    'seat_status',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _boardingFromMeta = const VerificationMeta('boardingFrom');
  @override
  late final GeneratedColumn<String> boardingFrom = GeneratedColumn<String>(
    'boarding_from',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _chartPreparedMeta = const VerificationMeta('chartPrepared');
  @override
  late final GeneratedColumn<bool> chartPrepared = GeneratedColumn<bool>(
    'chart_prepared',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("chart_prepared" IN (0, 1))'),
  );
  static const VerificationMeta _vehicleMeta = const VerificationMeta('vehicle');
  @override
  late final GeneratedColumn<String> vehicle = GeneratedColumn<String>(
    'vehicle',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _conductorPhoneMeta = const VerificationMeta('conductorPhone');
  @override
  late final GeneratedColumn<String> conductorPhone = GeneratedColumn<String>(
    'conductor_phone',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _busRouteMeta = const VerificationMeta('busRoute');
  @override
  late final GeneratedColumn<String> busRoute = GeneratedColumn<String>(
    'bus_route',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _platformMeta = const VerificationMeta('platform');
  @override
  late final GeneratedColumn<String> platform = GeneratedColumn<String>(
    'platform',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    check: () => status.isIn(const ['pending', 'saved', 'deleted', 'added']),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tripIdMeta = const VerificationMeta('tripId');
  @override
  late final GeneratedColumn<String> tripId = GeneratedColumn<String>(
    'trip_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    identity,
    source,
    senderCode,
    receivedAt,
    kind,
    reference,
    travelDate,
    departMinute,
    trainNumber,
    fromPlace,
    toPlace,
    travelClass,
    coach,
    seat,
    berth,
    seatStatus,
    boardingFrom,
    chartPrepared,
    vehicle,
    conductorPhone,
    busRoute,
    platform,
    status,
    tripId,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'ticket_drafts';
  @override
  VerificationContext validateIntegrity(Insertable<TicketDraftRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('identity')) {
      context.handle(_identityMeta, identity.isAcceptableOrUnknown(data['identity']!, _identityMeta));
    } else if (isInserting) {
      context.missing(_identityMeta);
    }
    if (data.containsKey('source')) {
      context.handle(_sourceMeta, source.isAcceptableOrUnknown(data['source']!, _sourceMeta));
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('sender_code')) {
      context.handle(_senderCodeMeta, senderCode.isAcceptableOrUnknown(data['sender_code']!, _senderCodeMeta));
    }
    if (data.containsKey('received_at')) {
      context.handle(_receivedAtMeta, receivedAt.isAcceptableOrUnknown(data['received_at']!, _receivedAtMeta));
    } else if (isInserting) {
      context.missing(_receivedAtMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(_kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('reference')) {
      context.handle(_referenceMeta, reference.isAcceptableOrUnknown(data['reference']!, _referenceMeta));
    } else if (isInserting) {
      context.missing(_referenceMeta);
    }
    if (data.containsKey('travel_date')) {
      context.handle(_travelDateMeta, travelDate.isAcceptableOrUnknown(data['travel_date']!, _travelDateMeta));
    }
    if (data.containsKey('depart_minute')) {
      context.handle(_departMinuteMeta, departMinute.isAcceptableOrUnknown(data['depart_minute']!, _departMinuteMeta));
    }
    if (data.containsKey('train_number')) {
      context.handle(_trainNumberMeta, trainNumber.isAcceptableOrUnknown(data['train_number']!, _trainNumberMeta));
    }
    if (data.containsKey('from_place')) {
      context.handle(_fromPlaceMeta, fromPlace.isAcceptableOrUnknown(data['from_place']!, _fromPlaceMeta));
    }
    if (data.containsKey('to_place')) {
      context.handle(_toPlaceMeta, toPlace.isAcceptableOrUnknown(data['to_place']!, _toPlaceMeta));
    }
    if (data.containsKey('travel_class')) {
      context.handle(_travelClassMeta, travelClass.isAcceptableOrUnknown(data['travel_class']!, _travelClassMeta));
    }
    if (data.containsKey('coach')) {
      context.handle(_coachMeta, coach.isAcceptableOrUnknown(data['coach']!, _coachMeta));
    }
    if (data.containsKey('seat')) {
      context.handle(_seatMeta, seat.isAcceptableOrUnknown(data['seat']!, _seatMeta));
    }
    if (data.containsKey('berth')) {
      context.handle(_berthMeta, berth.isAcceptableOrUnknown(data['berth']!, _berthMeta));
    }
    if (data.containsKey('seat_status')) {
      context.handle(_seatStatusMeta, seatStatus.isAcceptableOrUnknown(data['seat_status']!, _seatStatusMeta));
    }
    if (data.containsKey('boarding_from')) {
      context.handle(_boardingFromMeta, boardingFrom.isAcceptableOrUnknown(data['boarding_from']!, _boardingFromMeta));
    }
    if (data.containsKey('chart_prepared')) {
      context.handle(
        _chartPreparedMeta,
        chartPrepared.isAcceptableOrUnknown(data['chart_prepared']!, _chartPreparedMeta),
      );
    }
    if (data.containsKey('vehicle')) {
      context.handle(_vehicleMeta, vehicle.isAcceptableOrUnknown(data['vehicle']!, _vehicleMeta));
    }
    if (data.containsKey('conductor_phone')) {
      context.handle(
        _conductorPhoneMeta,
        conductorPhone.isAcceptableOrUnknown(data['conductor_phone']!, _conductorPhoneMeta),
      );
    }
    if (data.containsKey('bus_route')) {
      context.handle(_busRouteMeta, busRoute.isAcceptableOrUnknown(data['bus_route']!, _busRouteMeta));
    }
    if (data.containsKey('platform')) {
      context.handle(_platformMeta, platform.isAcceptableOrUnknown(data['platform']!, _platformMeta));
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta, status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('trip_id')) {
      context.handle(_tripIdMeta, tripId.isAcceptableOrUnknown(data['trip_id']!, _tripIdMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta, updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TicketDraftRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TicketDraftRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      identity: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}identity'])!,
      source: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}source'])!,
      senderCode: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}sender_code']),
      receivedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}received_at'])!,
      kind: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      reference: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}reference'])!,
      travelDate: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}travel_date']),
      departMinute: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}depart_minute']),
      trainNumber: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}train_number']),
      fromPlace: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}from_place']),
      toPlace: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}to_place']),
      travelClass: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}travel_class']),
      coach: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}coach']),
      seat: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}seat']),
      berth: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}berth']),
      seatStatus: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}seat_status']),
      boardingFrom: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}boarding_from']),
      chartPrepared: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}chart_prepared']),
      vehicle: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}vehicle']),
      conductorPhone: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}conductor_phone']),
      busRoute: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}bus_route']),
      platform: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}platform']),
      status: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      tripId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}trip_id']),
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $TicketDraftsTable createAlias(String alias) {
    return $TicketDraftsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class TicketDraftRow extends DataClass implements Insertable<TicketDraftRow> {
  final String id;

  /// The SMS identity (sender code and text), as for payments.
  final String identity;

  /// sms or paste.
  final String source;
  final String? senderCode;
  final int receivedAt;

  /// train, or bus for the bus operator's journey-day message.
  final String kind;

  /// The PNR or the bus ticket's reference.
  final String reference;

  /// The day it leaves, yyyy-mm-dd, and when, in minutes after midnight.
  final String? travelDate;
  final int? departMinute;
  final String? trainNumber;
  final String? fromPlace;
  final String? toPlace;
  final String? travelClass;

  /// The first passenger's coach, seat and berth, or their status, such as
  /// WL 9. A bus has only a seat. The SMS gives a train's seat number, never
  /// its berth (owner, 19 Dec 2026).
  final String? coach;
  final String? seat;
  final String? berth;
  final String? seatStatus;
  final String? boardingFrom;
  final bool? chartPrepared;

  /// A bus's number plate, the conductor's phone, its route and platform.
  final String? vehicle;
  final String? conductorPhone;
  final String? busRoute;
  final String? platform;

  /// pending (in the Review Inbox), saved, deleted, or added (to a saved
  /// ticket, without review).
  final String status;

  /// The ticket it was saved as or added to; for a pending one, the saved
  /// ticket with the same PNR, which Review changes instead of adding a new
  /// one.
  final String? tripId;
  final int createdAt;
  final int updatedAt;
  const TicketDraftRow({
    required this.id,
    required this.identity,
    required this.source,
    this.senderCode,
    required this.receivedAt,
    required this.kind,
    required this.reference,
    this.travelDate,
    this.departMinute,
    this.trainNumber,
    this.fromPlace,
    this.toPlace,
    this.travelClass,
    this.coach,
    this.seat,
    this.berth,
    this.seatStatus,
    this.boardingFrom,
    this.chartPrepared,
    this.vehicle,
    this.conductorPhone,
    this.busRoute,
    this.platform,
    required this.status,
    this.tripId,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['identity'] = Variable<String>(identity);
    map['source'] = Variable<String>(source);
    if (!nullToAbsent || senderCode != null) {
      map['sender_code'] = Variable<String>(senderCode);
    }
    map['received_at'] = Variable<int>(receivedAt);
    map['kind'] = Variable<String>(kind);
    map['reference'] = Variable<String>(reference);
    if (!nullToAbsent || travelDate != null) {
      map['travel_date'] = Variable<String>(travelDate);
    }
    if (!nullToAbsent || departMinute != null) {
      map['depart_minute'] = Variable<int>(departMinute);
    }
    if (!nullToAbsent || trainNumber != null) {
      map['train_number'] = Variable<String>(trainNumber);
    }
    if (!nullToAbsent || fromPlace != null) {
      map['from_place'] = Variable<String>(fromPlace);
    }
    if (!nullToAbsent || toPlace != null) {
      map['to_place'] = Variable<String>(toPlace);
    }
    if (!nullToAbsent || travelClass != null) {
      map['travel_class'] = Variable<String>(travelClass);
    }
    if (!nullToAbsent || coach != null) {
      map['coach'] = Variable<String>(coach);
    }
    if (!nullToAbsent || seat != null) {
      map['seat'] = Variable<String>(seat);
    }
    if (!nullToAbsent || berth != null) {
      map['berth'] = Variable<String>(berth);
    }
    if (!nullToAbsent || seatStatus != null) {
      map['seat_status'] = Variable<String>(seatStatus);
    }
    if (!nullToAbsent || boardingFrom != null) {
      map['boarding_from'] = Variable<String>(boardingFrom);
    }
    if (!nullToAbsent || chartPrepared != null) {
      map['chart_prepared'] = Variable<bool>(chartPrepared);
    }
    if (!nullToAbsent || vehicle != null) {
      map['vehicle'] = Variable<String>(vehicle);
    }
    if (!nullToAbsent || conductorPhone != null) {
      map['conductor_phone'] = Variable<String>(conductorPhone);
    }
    if (!nullToAbsent || busRoute != null) {
      map['bus_route'] = Variable<String>(busRoute);
    }
    if (!nullToAbsent || platform != null) {
      map['platform'] = Variable<String>(platform);
    }
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || tripId != null) {
      map['trip_id'] = Variable<String>(tripId);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  TicketDraftsCompanion toCompanion(bool nullToAbsent) {
    return TicketDraftsCompanion(
      id: Value(id),
      identity: Value(identity),
      source: Value(source),
      senderCode: senderCode == null && nullToAbsent ? const Value.absent() : Value(senderCode),
      receivedAt: Value(receivedAt),
      kind: Value(kind),
      reference: Value(reference),
      travelDate: travelDate == null && nullToAbsent ? const Value.absent() : Value(travelDate),
      departMinute: departMinute == null && nullToAbsent ? const Value.absent() : Value(departMinute),
      trainNumber: trainNumber == null && nullToAbsent ? const Value.absent() : Value(trainNumber),
      fromPlace: fromPlace == null && nullToAbsent ? const Value.absent() : Value(fromPlace),
      toPlace: toPlace == null && nullToAbsent ? const Value.absent() : Value(toPlace),
      travelClass: travelClass == null && nullToAbsent ? const Value.absent() : Value(travelClass),
      coach: coach == null && nullToAbsent ? const Value.absent() : Value(coach),
      seat: seat == null && nullToAbsent ? const Value.absent() : Value(seat),
      berth: berth == null && nullToAbsent ? const Value.absent() : Value(berth),
      seatStatus: seatStatus == null && nullToAbsent ? const Value.absent() : Value(seatStatus),
      boardingFrom: boardingFrom == null && nullToAbsent ? const Value.absent() : Value(boardingFrom),
      chartPrepared: chartPrepared == null && nullToAbsent ? const Value.absent() : Value(chartPrepared),
      vehicle: vehicle == null && nullToAbsent ? const Value.absent() : Value(vehicle),
      conductorPhone: conductorPhone == null && nullToAbsent ? const Value.absent() : Value(conductorPhone),
      busRoute: busRoute == null && nullToAbsent ? const Value.absent() : Value(busRoute),
      platform: platform == null && nullToAbsent ? const Value.absent() : Value(platform),
      status: Value(status),
      tripId: tripId == null && nullToAbsent ? const Value.absent() : Value(tripId),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory TicketDraftRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TicketDraftRow(
      id: serializer.fromJson<String>(json['id']),
      identity: serializer.fromJson<String>(json['identity']),
      source: serializer.fromJson<String>(json['source']),
      senderCode: serializer.fromJson<String?>(json['senderCode']),
      receivedAt: serializer.fromJson<int>(json['receivedAt']),
      kind: serializer.fromJson<String>(json['kind']),
      reference: serializer.fromJson<String>(json['reference']),
      travelDate: serializer.fromJson<String?>(json['travelDate']),
      departMinute: serializer.fromJson<int?>(json['departMinute']),
      trainNumber: serializer.fromJson<String?>(json['trainNumber']),
      fromPlace: serializer.fromJson<String?>(json['fromPlace']),
      toPlace: serializer.fromJson<String?>(json['toPlace']),
      travelClass: serializer.fromJson<String?>(json['travelClass']),
      coach: serializer.fromJson<String?>(json['coach']),
      seat: serializer.fromJson<String?>(json['seat']),
      berth: serializer.fromJson<String?>(json['berth']),
      seatStatus: serializer.fromJson<String?>(json['seatStatus']),
      boardingFrom: serializer.fromJson<String?>(json['boardingFrom']),
      chartPrepared: serializer.fromJson<bool?>(json['chartPrepared']),
      vehicle: serializer.fromJson<String?>(json['vehicle']),
      conductorPhone: serializer.fromJson<String?>(json['conductorPhone']),
      busRoute: serializer.fromJson<String?>(json['busRoute']),
      platform: serializer.fromJson<String?>(json['platform']),
      status: serializer.fromJson<String>(json['status']),
      tripId: serializer.fromJson<String?>(json['tripId']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'identity': serializer.toJson<String>(identity),
      'source': serializer.toJson<String>(source),
      'senderCode': serializer.toJson<String?>(senderCode),
      'receivedAt': serializer.toJson<int>(receivedAt),
      'kind': serializer.toJson<String>(kind),
      'reference': serializer.toJson<String>(reference),
      'travelDate': serializer.toJson<String?>(travelDate),
      'departMinute': serializer.toJson<int?>(departMinute),
      'trainNumber': serializer.toJson<String?>(trainNumber),
      'fromPlace': serializer.toJson<String?>(fromPlace),
      'toPlace': serializer.toJson<String?>(toPlace),
      'travelClass': serializer.toJson<String?>(travelClass),
      'coach': serializer.toJson<String?>(coach),
      'seat': serializer.toJson<String?>(seat),
      'berth': serializer.toJson<String?>(berth),
      'seatStatus': serializer.toJson<String?>(seatStatus),
      'boardingFrom': serializer.toJson<String?>(boardingFrom),
      'chartPrepared': serializer.toJson<bool?>(chartPrepared),
      'vehicle': serializer.toJson<String?>(vehicle),
      'conductorPhone': serializer.toJson<String?>(conductorPhone),
      'busRoute': serializer.toJson<String?>(busRoute),
      'platform': serializer.toJson<String?>(platform),
      'status': serializer.toJson<String>(status),
      'tripId': serializer.toJson<String?>(tripId),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  TicketDraftRow copyWith({
    String? id,
    String? identity,
    String? source,
    Value<String?> senderCode = const Value.absent(),
    int? receivedAt,
    String? kind,
    String? reference,
    Value<String?> travelDate = const Value.absent(),
    Value<int?> departMinute = const Value.absent(),
    Value<String?> trainNumber = const Value.absent(),
    Value<String?> fromPlace = const Value.absent(),
    Value<String?> toPlace = const Value.absent(),
    Value<String?> travelClass = const Value.absent(),
    Value<String?> coach = const Value.absent(),
    Value<String?> seat = const Value.absent(),
    Value<String?> berth = const Value.absent(),
    Value<String?> seatStatus = const Value.absent(),
    Value<String?> boardingFrom = const Value.absent(),
    Value<bool?> chartPrepared = const Value.absent(),
    Value<String?> vehicle = const Value.absent(),
    Value<String?> conductorPhone = const Value.absent(),
    Value<String?> busRoute = const Value.absent(),
    Value<String?> platform = const Value.absent(),
    String? status,
    Value<String?> tripId = const Value.absent(),
    int? createdAt,
    int? updatedAt,
  }) => TicketDraftRow(
    id: id ?? this.id,
    identity: identity ?? this.identity,
    source: source ?? this.source,
    senderCode: senderCode.present ? senderCode.value : this.senderCode,
    receivedAt: receivedAt ?? this.receivedAt,
    kind: kind ?? this.kind,
    reference: reference ?? this.reference,
    travelDate: travelDate.present ? travelDate.value : this.travelDate,
    departMinute: departMinute.present ? departMinute.value : this.departMinute,
    trainNumber: trainNumber.present ? trainNumber.value : this.trainNumber,
    fromPlace: fromPlace.present ? fromPlace.value : this.fromPlace,
    toPlace: toPlace.present ? toPlace.value : this.toPlace,
    travelClass: travelClass.present ? travelClass.value : this.travelClass,
    coach: coach.present ? coach.value : this.coach,
    seat: seat.present ? seat.value : this.seat,
    berth: berth.present ? berth.value : this.berth,
    seatStatus: seatStatus.present ? seatStatus.value : this.seatStatus,
    boardingFrom: boardingFrom.present ? boardingFrom.value : this.boardingFrom,
    chartPrepared: chartPrepared.present ? chartPrepared.value : this.chartPrepared,
    vehicle: vehicle.present ? vehicle.value : this.vehicle,
    conductorPhone: conductorPhone.present ? conductorPhone.value : this.conductorPhone,
    busRoute: busRoute.present ? busRoute.value : this.busRoute,
    platform: platform.present ? platform.value : this.platform,
    status: status ?? this.status,
    tripId: tripId.present ? tripId.value : this.tripId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  TicketDraftRow copyWithCompanion(TicketDraftsCompanion data) {
    return TicketDraftRow(
      id: data.id.present ? data.id.value : this.id,
      identity: data.identity.present ? data.identity.value : this.identity,
      source: data.source.present ? data.source.value : this.source,
      senderCode: data.senderCode.present ? data.senderCode.value : this.senderCode,
      receivedAt: data.receivedAt.present ? data.receivedAt.value : this.receivedAt,
      kind: data.kind.present ? data.kind.value : this.kind,
      reference: data.reference.present ? data.reference.value : this.reference,
      travelDate: data.travelDate.present ? data.travelDate.value : this.travelDate,
      departMinute: data.departMinute.present ? data.departMinute.value : this.departMinute,
      trainNumber: data.trainNumber.present ? data.trainNumber.value : this.trainNumber,
      fromPlace: data.fromPlace.present ? data.fromPlace.value : this.fromPlace,
      toPlace: data.toPlace.present ? data.toPlace.value : this.toPlace,
      travelClass: data.travelClass.present ? data.travelClass.value : this.travelClass,
      coach: data.coach.present ? data.coach.value : this.coach,
      seat: data.seat.present ? data.seat.value : this.seat,
      berth: data.berth.present ? data.berth.value : this.berth,
      seatStatus: data.seatStatus.present ? data.seatStatus.value : this.seatStatus,
      boardingFrom: data.boardingFrom.present ? data.boardingFrom.value : this.boardingFrom,
      chartPrepared: data.chartPrepared.present ? data.chartPrepared.value : this.chartPrepared,
      vehicle: data.vehicle.present ? data.vehicle.value : this.vehicle,
      conductorPhone: data.conductorPhone.present ? data.conductorPhone.value : this.conductorPhone,
      busRoute: data.busRoute.present ? data.busRoute.value : this.busRoute,
      platform: data.platform.present ? data.platform.value : this.platform,
      status: data.status.present ? data.status.value : this.status,
      tripId: data.tripId.present ? data.tripId.value : this.tripId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TicketDraftRow(')
          ..write('id: $id, ')
          ..write('identity: $identity, ')
          ..write('source: $source, ')
          ..write('senderCode: $senderCode, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('kind: $kind, ')
          ..write('reference: $reference, ')
          ..write('travelDate: $travelDate, ')
          ..write('departMinute: $departMinute, ')
          ..write('trainNumber: $trainNumber, ')
          ..write('fromPlace: $fromPlace, ')
          ..write('toPlace: $toPlace, ')
          ..write('travelClass: $travelClass, ')
          ..write('coach: $coach, ')
          ..write('seat: $seat, ')
          ..write('berth: $berth, ')
          ..write('seatStatus: $seatStatus, ')
          ..write('boardingFrom: $boardingFrom, ')
          ..write('chartPrepared: $chartPrepared, ')
          ..write('vehicle: $vehicle, ')
          ..write('conductorPhone: $conductorPhone, ')
          ..write('busRoute: $busRoute, ')
          ..write('platform: $platform, ')
          ..write('status: $status, ')
          ..write('tripId: $tripId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    identity,
    source,
    senderCode,
    receivedAt,
    kind,
    reference,
    travelDate,
    departMinute,
    trainNumber,
    fromPlace,
    toPlace,
    travelClass,
    coach,
    seat,
    berth,
    seatStatus,
    boardingFrom,
    chartPrepared,
    vehicle,
    conductorPhone,
    busRoute,
    platform,
    status,
    tripId,
    createdAt,
    updatedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TicketDraftRow &&
          other.id == this.id &&
          other.identity == this.identity &&
          other.source == this.source &&
          other.senderCode == this.senderCode &&
          other.receivedAt == this.receivedAt &&
          other.kind == this.kind &&
          other.reference == this.reference &&
          other.travelDate == this.travelDate &&
          other.departMinute == this.departMinute &&
          other.trainNumber == this.trainNumber &&
          other.fromPlace == this.fromPlace &&
          other.toPlace == this.toPlace &&
          other.travelClass == this.travelClass &&
          other.coach == this.coach &&
          other.seat == this.seat &&
          other.berth == this.berth &&
          other.seatStatus == this.seatStatus &&
          other.boardingFrom == this.boardingFrom &&
          other.chartPrepared == this.chartPrepared &&
          other.vehicle == this.vehicle &&
          other.conductorPhone == this.conductorPhone &&
          other.busRoute == this.busRoute &&
          other.platform == this.platform &&
          other.status == this.status &&
          other.tripId == this.tripId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class TicketDraftsCompanion extends UpdateCompanion<TicketDraftRow> {
  final Value<String> id;
  final Value<String> identity;
  final Value<String> source;
  final Value<String?> senderCode;
  final Value<int> receivedAt;
  final Value<String> kind;
  final Value<String> reference;
  final Value<String?> travelDate;
  final Value<int?> departMinute;
  final Value<String?> trainNumber;
  final Value<String?> fromPlace;
  final Value<String?> toPlace;
  final Value<String?> travelClass;
  final Value<String?> coach;
  final Value<String?> seat;
  final Value<String?> berth;
  final Value<String?> seatStatus;
  final Value<String?> boardingFrom;
  final Value<bool?> chartPrepared;
  final Value<String?> vehicle;
  final Value<String?> conductorPhone;
  final Value<String?> busRoute;
  final Value<String?> platform;
  final Value<String> status;
  final Value<String?> tripId;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const TicketDraftsCompanion({
    this.id = const Value.absent(),
    this.identity = const Value.absent(),
    this.source = const Value.absent(),
    this.senderCode = const Value.absent(),
    this.receivedAt = const Value.absent(),
    this.kind = const Value.absent(),
    this.reference = const Value.absent(),
    this.travelDate = const Value.absent(),
    this.departMinute = const Value.absent(),
    this.trainNumber = const Value.absent(),
    this.fromPlace = const Value.absent(),
    this.toPlace = const Value.absent(),
    this.travelClass = const Value.absent(),
    this.coach = const Value.absent(),
    this.seat = const Value.absent(),
    this.berth = const Value.absent(),
    this.seatStatus = const Value.absent(),
    this.boardingFrom = const Value.absent(),
    this.chartPrepared = const Value.absent(),
    this.vehicle = const Value.absent(),
    this.conductorPhone = const Value.absent(),
    this.busRoute = const Value.absent(),
    this.platform = const Value.absent(),
    this.status = const Value.absent(),
    this.tripId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TicketDraftsCompanion.insert({
    required String id,
    required String identity,
    required String source,
    this.senderCode = const Value.absent(),
    required int receivedAt,
    required String kind,
    required String reference,
    this.travelDate = const Value.absent(),
    this.departMinute = const Value.absent(),
    this.trainNumber = const Value.absent(),
    this.fromPlace = const Value.absent(),
    this.toPlace = const Value.absent(),
    this.travelClass = const Value.absent(),
    this.coach = const Value.absent(),
    this.seat = const Value.absent(),
    this.berth = const Value.absent(),
    this.seatStatus = const Value.absent(),
    this.boardingFrom = const Value.absent(),
    this.chartPrepared = const Value.absent(),
    this.vehicle = const Value.absent(),
    this.conductorPhone = const Value.absent(),
    this.busRoute = const Value.absent(),
    this.platform = const Value.absent(),
    required String status,
    this.tripId = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       identity = Value(identity),
       source = Value(source),
       receivedAt = Value(receivedAt),
       kind = Value(kind),
       reference = Value(reference),
       status = Value(status),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<TicketDraftRow> custom({
    Expression<String>? id,
    Expression<String>? identity,
    Expression<String>? source,
    Expression<String>? senderCode,
    Expression<int>? receivedAt,
    Expression<String>? kind,
    Expression<String>? reference,
    Expression<String>? travelDate,
    Expression<int>? departMinute,
    Expression<String>? trainNumber,
    Expression<String>? fromPlace,
    Expression<String>? toPlace,
    Expression<String>? travelClass,
    Expression<String>? coach,
    Expression<String>? seat,
    Expression<String>? berth,
    Expression<String>? seatStatus,
    Expression<String>? boardingFrom,
    Expression<bool>? chartPrepared,
    Expression<String>? vehicle,
    Expression<String>? conductorPhone,
    Expression<String>? busRoute,
    Expression<String>? platform,
    Expression<String>? status,
    Expression<String>? tripId,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (identity != null) 'identity': identity,
      if (source != null) 'source': source,
      if (senderCode != null) 'sender_code': senderCode,
      if (receivedAt != null) 'received_at': receivedAt,
      if (kind != null) 'kind': kind,
      if (reference != null) 'reference': reference,
      if (travelDate != null) 'travel_date': travelDate,
      if (departMinute != null) 'depart_minute': departMinute,
      if (trainNumber != null) 'train_number': trainNumber,
      if (fromPlace != null) 'from_place': fromPlace,
      if (toPlace != null) 'to_place': toPlace,
      if (travelClass != null) 'travel_class': travelClass,
      if (coach != null) 'coach': coach,
      if (seat != null) 'seat': seat,
      if (berth != null) 'berth': berth,
      if (seatStatus != null) 'seat_status': seatStatus,
      if (boardingFrom != null) 'boarding_from': boardingFrom,
      if (chartPrepared != null) 'chart_prepared': chartPrepared,
      if (vehicle != null) 'vehicle': vehicle,
      if (conductorPhone != null) 'conductor_phone': conductorPhone,
      if (busRoute != null) 'bus_route': busRoute,
      if (platform != null) 'platform': platform,
      if (status != null) 'status': status,
      if (tripId != null) 'trip_id': tripId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TicketDraftsCompanion copyWith({
    Value<String>? id,
    Value<String>? identity,
    Value<String>? source,
    Value<String?>? senderCode,
    Value<int>? receivedAt,
    Value<String>? kind,
    Value<String>? reference,
    Value<String?>? travelDate,
    Value<int?>? departMinute,
    Value<String?>? trainNumber,
    Value<String?>? fromPlace,
    Value<String?>? toPlace,
    Value<String?>? travelClass,
    Value<String?>? coach,
    Value<String?>? seat,
    Value<String?>? berth,
    Value<String?>? seatStatus,
    Value<String?>? boardingFrom,
    Value<bool?>? chartPrepared,
    Value<String?>? vehicle,
    Value<String?>? conductorPhone,
    Value<String?>? busRoute,
    Value<String?>? platform,
    Value<String>? status,
    Value<String?>? tripId,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return TicketDraftsCompanion(
      id: id ?? this.id,
      identity: identity ?? this.identity,
      source: source ?? this.source,
      senderCode: senderCode ?? this.senderCode,
      receivedAt: receivedAt ?? this.receivedAt,
      kind: kind ?? this.kind,
      reference: reference ?? this.reference,
      travelDate: travelDate ?? this.travelDate,
      departMinute: departMinute ?? this.departMinute,
      trainNumber: trainNumber ?? this.trainNumber,
      fromPlace: fromPlace ?? this.fromPlace,
      toPlace: toPlace ?? this.toPlace,
      travelClass: travelClass ?? this.travelClass,
      coach: coach ?? this.coach,
      seat: seat ?? this.seat,
      berth: berth ?? this.berth,
      seatStatus: seatStatus ?? this.seatStatus,
      boardingFrom: boardingFrom ?? this.boardingFrom,
      chartPrepared: chartPrepared ?? this.chartPrepared,
      vehicle: vehicle ?? this.vehicle,
      conductorPhone: conductorPhone ?? this.conductorPhone,
      busRoute: busRoute ?? this.busRoute,
      platform: platform ?? this.platform,
      status: status ?? this.status,
      tripId: tripId ?? this.tripId,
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
    if (identity.present) {
      map['identity'] = Variable<String>(identity.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (senderCode.present) {
      map['sender_code'] = Variable<String>(senderCode.value);
    }
    if (receivedAt.present) {
      map['received_at'] = Variable<int>(receivedAt.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (reference.present) {
      map['reference'] = Variable<String>(reference.value);
    }
    if (travelDate.present) {
      map['travel_date'] = Variable<String>(travelDate.value);
    }
    if (departMinute.present) {
      map['depart_minute'] = Variable<int>(departMinute.value);
    }
    if (trainNumber.present) {
      map['train_number'] = Variable<String>(trainNumber.value);
    }
    if (fromPlace.present) {
      map['from_place'] = Variable<String>(fromPlace.value);
    }
    if (toPlace.present) {
      map['to_place'] = Variable<String>(toPlace.value);
    }
    if (travelClass.present) {
      map['travel_class'] = Variable<String>(travelClass.value);
    }
    if (coach.present) {
      map['coach'] = Variable<String>(coach.value);
    }
    if (seat.present) {
      map['seat'] = Variable<String>(seat.value);
    }
    if (berth.present) {
      map['berth'] = Variable<String>(berth.value);
    }
    if (seatStatus.present) {
      map['seat_status'] = Variable<String>(seatStatus.value);
    }
    if (boardingFrom.present) {
      map['boarding_from'] = Variable<String>(boardingFrom.value);
    }
    if (chartPrepared.present) {
      map['chart_prepared'] = Variable<bool>(chartPrepared.value);
    }
    if (vehicle.present) {
      map['vehicle'] = Variable<String>(vehicle.value);
    }
    if (conductorPhone.present) {
      map['conductor_phone'] = Variable<String>(conductorPhone.value);
    }
    if (busRoute.present) {
      map['bus_route'] = Variable<String>(busRoute.value);
    }
    if (platform.present) {
      map['platform'] = Variable<String>(platform.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (tripId.present) {
      map['trip_id'] = Variable<String>(tripId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TicketDraftsCompanion(')
          ..write('id: $id, ')
          ..write('identity: $identity, ')
          ..write('source: $source, ')
          ..write('senderCode: $senderCode, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('kind: $kind, ')
          ..write('reference: $reference, ')
          ..write('travelDate: $travelDate, ')
          ..write('departMinute: $departMinute, ')
          ..write('trainNumber: $trainNumber, ')
          ..write('fromPlace: $fromPlace, ')
          ..write('toPlace: $toPlace, ')
          ..write('travelClass: $travelClass, ')
          ..write('coach: $coach, ')
          ..write('seat: $seat, ')
          ..write('berth: $berth, ')
          ..write('seatStatus: $seatStatus, ')
          ..write('boardingFrom: $boardingFrom, ')
          ..write('chartPrepared: $chartPrepared, ')
          ..write('vehicle: $vehicle, ')
          ..write('conductorPhone: $conductorPhone, ')
          ..write('busRoute: $busRoute, ')
          ..write('platform: $platform, ')
          ..write('status: $status, ')
          ..write('tripId: $tripId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ShowsTable extends Shows with TableInfo<$ShowsTable, ShowRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ShowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _appMeta = const VerificationMeta('app');
  @override
  late final GeneratedColumn<String> app = GeneratedColumn<String>(
    'app',
    aliasedName,
    false,
    check: () => app.isIn(const ['bookMyShow', 'district']),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bookingIdMeta = const VerificationMeta('bookingId');
  @override
  late final GeneratedColumn<String> bookingId = GeneratedColumn<String>(
    'booking_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _certificateMeta = const VerificationMeta('certificate');
  @override
  late final GeneratedColumn<String> certificate = GeneratedColumn<String>(
    'certificate',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _languageMeta = const VerificationMeta('language');
  @override
  late final GeneratedColumn<String> language = GeneratedColumn<String>(
    'language',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _formatMeta = const VerificationMeta('format');
  @override
  late final GeneratedColumn<String> format = GeneratedColumn<String>(
    'format',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _venueMeta = const VerificationMeta('venue');
  @override
  late final GeneratedColumn<String> venue = GeneratedColumn<String>(
    'venue',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _screenMeta = const VerificationMeta('screen');
  @override
  late final GeneratedColumn<String> screen = GeneratedColumn<String>(
    'screen',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _cityMeta = const VerificationMeta('city');
  @override
  late final GeneratedColumn<String> city = GeneratedColumn<String>(
    'city',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _showDateMeta = const VerificationMeta('showDate');
  @override
  late final GeneratedColumn<String> showDate = GeneratedColumn<String>(
    'show_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startMinuteMeta = const VerificationMeta('startMinute');
  @override
  late final GeneratedColumn<int> startMinute = GeneratedColumn<int>(
    'start_minute',
    aliasedName,
    false,
    check: () => ComparableExpr(startMinute).isBetweenValues(0, 1439),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _seatClassMeta = const VerificationMeta('seatClass');
  @override
  late final GeneratedColumn<String> seatClass = GeneratedColumn<String>(
    'seat_class',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _seatsMeta = const VerificationMeta('seats');
  @override
  late final GeneratedColumn<String> seats = GeneratedColumn<String>(
    'seats',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ticketsMeta = const VerificationMeta('tickets');
  @override
  late final GeneratedColumn<int> tickets = GeneratedColumn<int>(
    'tickets',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _qrTextMeta = const VerificationMeta('qrText');
  @override
  late final GeneratedColumn<String> qrText = GeneratedColumn<String>(
    'qr_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _totalPaiseMeta = const VerificationMeta('totalPaise');
  @override
  late final GeneratedColumn<int> totalPaise = GeneratedColumn<int>(
    'total_paise',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pictureUrlMeta = const VerificationMeta('pictureUrl');
  @override
  late final GeneratedColumn<String> pictureUrl = GeneratedColumn<String>(
    'picture_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pictureIdMeta = const VerificationMeta('pictureId');
  @override
  late final GeneratedColumn<String> pictureId = GeneratedColumn<String>(
    'picture_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ticketUrlMeta = const VerificationMeta('ticketUrl');
  @override
  late final GeneratedColumn<String> ticketUrl = GeneratedColumn<String>(
    'ticket_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    check: () => status.isIn(const ['pending', 'saved', 'deleted']),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _receivedAtMeta = const VerificationMeta('receivedAt');
  @override
  late final GeneratedColumn<int> receivedAt = GeneratedColumn<int>(
    'received_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    app,
    bookingId,
    title,
    certificate,
    language,
    format,
    venue,
    screen,
    city,
    showDate,
    startMinute,
    seatClass,
    seats,
    tickets,
    qrText,
    totalPaise,
    pictureUrl,
    pictureId,
    ticketUrl,
    status,
    receivedAt,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'shows';
  @override
  VerificationContext validateIntegrity(Insertable<ShowRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('app')) {
      context.handle(_appMeta, app.isAcceptableOrUnknown(data['app']!, _appMeta));
    } else if (isInserting) {
      context.missing(_appMeta);
    }
    if (data.containsKey('booking_id')) {
      context.handle(_bookingIdMeta, bookingId.isAcceptableOrUnknown(data['booking_id']!, _bookingIdMeta));
    } else if (isInserting) {
      context.missing(_bookingIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(_titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('certificate')) {
      context.handle(_certificateMeta, certificate.isAcceptableOrUnknown(data['certificate']!, _certificateMeta));
    }
    if (data.containsKey('language')) {
      context.handle(_languageMeta, language.isAcceptableOrUnknown(data['language']!, _languageMeta));
    }
    if (data.containsKey('format')) {
      context.handle(_formatMeta, format.isAcceptableOrUnknown(data['format']!, _formatMeta));
    }
    if (data.containsKey('venue')) {
      context.handle(_venueMeta, venue.isAcceptableOrUnknown(data['venue']!, _venueMeta));
    } else if (isInserting) {
      context.missing(_venueMeta);
    }
    if (data.containsKey('screen')) {
      context.handle(_screenMeta, screen.isAcceptableOrUnknown(data['screen']!, _screenMeta));
    }
    if (data.containsKey('city')) {
      context.handle(_cityMeta, city.isAcceptableOrUnknown(data['city']!, _cityMeta));
    }
    if (data.containsKey('show_date')) {
      context.handle(_showDateMeta, showDate.isAcceptableOrUnknown(data['show_date']!, _showDateMeta));
    } else if (isInserting) {
      context.missing(_showDateMeta);
    }
    if (data.containsKey('start_minute')) {
      context.handle(_startMinuteMeta, startMinute.isAcceptableOrUnknown(data['start_minute']!, _startMinuteMeta));
    } else if (isInserting) {
      context.missing(_startMinuteMeta);
    }
    if (data.containsKey('seat_class')) {
      context.handle(_seatClassMeta, seatClass.isAcceptableOrUnknown(data['seat_class']!, _seatClassMeta));
    }
    if (data.containsKey('seats')) {
      context.handle(_seatsMeta, seats.isAcceptableOrUnknown(data['seats']!, _seatsMeta));
    } else if (isInserting) {
      context.missing(_seatsMeta);
    }
    if (data.containsKey('tickets')) {
      context.handle(_ticketsMeta, tickets.isAcceptableOrUnknown(data['tickets']!, _ticketsMeta));
    }
    if (data.containsKey('qr_text')) {
      context.handle(_qrTextMeta, qrText.isAcceptableOrUnknown(data['qr_text']!, _qrTextMeta));
    }
    if (data.containsKey('total_paise')) {
      context.handle(_totalPaiseMeta, totalPaise.isAcceptableOrUnknown(data['total_paise']!, _totalPaiseMeta));
    }
    if (data.containsKey('picture_url')) {
      context.handle(_pictureUrlMeta, pictureUrl.isAcceptableOrUnknown(data['picture_url']!, _pictureUrlMeta));
    }
    if (data.containsKey('picture_id')) {
      context.handle(_pictureIdMeta, pictureId.isAcceptableOrUnknown(data['picture_id']!, _pictureIdMeta));
    }
    if (data.containsKey('ticket_url')) {
      context.handle(_ticketUrlMeta, ticketUrl.isAcceptableOrUnknown(data['ticket_url']!, _ticketUrlMeta));
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta, status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('received_at')) {
      context.handle(_receivedAtMeta, receivedAt.isAcceptableOrUnknown(data['received_at']!, _receivedAtMeta));
    } else if (isInserting) {
      context.missing(_receivedAtMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta, updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ShowRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ShowRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      app: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}app'])!,
      bookingId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}booking_id'])!,
      title: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      certificate: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}certificate']),
      language: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}language']),
      format: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}format']),
      venue: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}venue'])!,
      screen: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}screen']),
      city: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}city']),
      showDate: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}show_date'])!,
      startMinute: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}start_minute'])!,
      seatClass: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}seat_class']),
      seats: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}seats'])!,
      tickets: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}tickets']),
      qrText: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}qr_text']),
      totalPaise: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}total_paise']),
      pictureUrl: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}picture_url']),
      pictureId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}picture_id']),
      ticketUrl: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}ticket_url']),
      status: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      receivedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}received_at'])!,
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $ShowsTable createAlias(String alias) {
    return $ShowsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class ShowRow extends DataClass implements Insertable<ShowRow> {
  final String id;

  /// Where it was booked; it sets the ticket's colours and Open app.
  final String app;

  /// One booking is one ticket, however many emails tell of it.
  final String bookingId;
  final String title;
  final String? certificate;
  final String? language;
  final String? format;
  final String venue;
  final String? screen;
  final String? city;

  /// The show's day, yyyy-mm-dd, and its start in minutes after midnight, by
  /// the venue's clock.
  final String showDate;
  final int startMinute;
  final String? seatClass;

  /// The seats, split by commas.
  final String seats;
  final int? tickets;

  /// What the ticket's QR code says; null when the email doesn't tell.
  final String? qrText;

  /// Shown on the ticket only: the spend comes from the bank's message.
  final int? totalPaise;

  /// Where the movie's picture is, and its file id once it is downloaded and
  /// kept encrypted (ADR 0010). An empty address means it was looked for and
  /// not found, so it is not looked for again.
  final String? pictureUrl;
  final String? pictureId;

  /// The booking's own page on BookMyShow, which its app opens on the ticket.
  /// It is private, so it is never logged or shown.
  final String? ticketUrl;
  final String status;

  /// UTC milliseconds.
  final int receivedAt;
  final int createdAt;
  final int updatedAt;
  const ShowRow({
    required this.id,
    required this.app,
    required this.bookingId,
    required this.title,
    this.certificate,
    this.language,
    this.format,
    required this.venue,
    this.screen,
    this.city,
    required this.showDate,
    required this.startMinute,
    this.seatClass,
    required this.seats,
    this.tickets,
    this.qrText,
    this.totalPaise,
    this.pictureUrl,
    this.pictureId,
    this.ticketUrl,
    required this.status,
    required this.receivedAt,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['app'] = Variable<String>(app);
    map['booking_id'] = Variable<String>(bookingId);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || certificate != null) {
      map['certificate'] = Variable<String>(certificate);
    }
    if (!nullToAbsent || language != null) {
      map['language'] = Variable<String>(language);
    }
    if (!nullToAbsent || format != null) {
      map['format'] = Variable<String>(format);
    }
    map['venue'] = Variable<String>(venue);
    if (!nullToAbsent || screen != null) {
      map['screen'] = Variable<String>(screen);
    }
    if (!nullToAbsent || city != null) {
      map['city'] = Variable<String>(city);
    }
    map['show_date'] = Variable<String>(showDate);
    map['start_minute'] = Variable<int>(startMinute);
    if (!nullToAbsent || seatClass != null) {
      map['seat_class'] = Variable<String>(seatClass);
    }
    map['seats'] = Variable<String>(seats);
    if (!nullToAbsent || tickets != null) {
      map['tickets'] = Variable<int>(tickets);
    }
    if (!nullToAbsent || qrText != null) {
      map['qr_text'] = Variable<String>(qrText);
    }
    if (!nullToAbsent || totalPaise != null) {
      map['total_paise'] = Variable<int>(totalPaise);
    }
    if (!nullToAbsent || pictureUrl != null) {
      map['picture_url'] = Variable<String>(pictureUrl);
    }
    if (!nullToAbsent || pictureId != null) {
      map['picture_id'] = Variable<String>(pictureId);
    }
    if (!nullToAbsent || ticketUrl != null) {
      map['ticket_url'] = Variable<String>(ticketUrl);
    }
    map['status'] = Variable<String>(status);
    map['received_at'] = Variable<int>(receivedAt);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  ShowsCompanion toCompanion(bool nullToAbsent) {
    return ShowsCompanion(
      id: Value(id),
      app: Value(app),
      bookingId: Value(bookingId),
      title: Value(title),
      certificate: certificate == null && nullToAbsent ? const Value.absent() : Value(certificate),
      language: language == null && nullToAbsent ? const Value.absent() : Value(language),
      format: format == null && nullToAbsent ? const Value.absent() : Value(format),
      venue: Value(venue),
      screen: screen == null && nullToAbsent ? const Value.absent() : Value(screen),
      city: city == null && nullToAbsent ? const Value.absent() : Value(city),
      showDate: Value(showDate),
      startMinute: Value(startMinute),
      seatClass: seatClass == null && nullToAbsent ? const Value.absent() : Value(seatClass),
      seats: Value(seats),
      tickets: tickets == null && nullToAbsent ? const Value.absent() : Value(tickets),
      qrText: qrText == null && nullToAbsent ? const Value.absent() : Value(qrText),
      totalPaise: totalPaise == null && nullToAbsent ? const Value.absent() : Value(totalPaise),
      pictureUrl: pictureUrl == null && nullToAbsent ? const Value.absent() : Value(pictureUrl),
      pictureId: pictureId == null && nullToAbsent ? const Value.absent() : Value(pictureId),
      ticketUrl: ticketUrl == null && nullToAbsent ? const Value.absent() : Value(ticketUrl),
      status: Value(status),
      receivedAt: Value(receivedAt),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory ShowRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ShowRow(
      id: serializer.fromJson<String>(json['id']),
      app: serializer.fromJson<String>(json['app']),
      bookingId: serializer.fromJson<String>(json['bookingId']),
      title: serializer.fromJson<String>(json['title']),
      certificate: serializer.fromJson<String?>(json['certificate']),
      language: serializer.fromJson<String?>(json['language']),
      format: serializer.fromJson<String?>(json['format']),
      venue: serializer.fromJson<String>(json['venue']),
      screen: serializer.fromJson<String?>(json['screen']),
      city: serializer.fromJson<String?>(json['city']),
      showDate: serializer.fromJson<String>(json['showDate']),
      startMinute: serializer.fromJson<int>(json['startMinute']),
      seatClass: serializer.fromJson<String?>(json['seatClass']),
      seats: serializer.fromJson<String>(json['seats']),
      tickets: serializer.fromJson<int?>(json['tickets']),
      qrText: serializer.fromJson<String?>(json['qrText']),
      totalPaise: serializer.fromJson<int?>(json['totalPaise']),
      pictureUrl: serializer.fromJson<String?>(json['pictureUrl']),
      pictureId: serializer.fromJson<String?>(json['pictureId']),
      ticketUrl: serializer.fromJson<String?>(json['ticketUrl']),
      status: serializer.fromJson<String>(json['status']),
      receivedAt: serializer.fromJson<int>(json['receivedAt']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'app': serializer.toJson<String>(app),
      'bookingId': serializer.toJson<String>(bookingId),
      'title': serializer.toJson<String>(title),
      'certificate': serializer.toJson<String?>(certificate),
      'language': serializer.toJson<String?>(language),
      'format': serializer.toJson<String?>(format),
      'venue': serializer.toJson<String>(venue),
      'screen': serializer.toJson<String?>(screen),
      'city': serializer.toJson<String?>(city),
      'showDate': serializer.toJson<String>(showDate),
      'startMinute': serializer.toJson<int>(startMinute),
      'seatClass': serializer.toJson<String?>(seatClass),
      'seats': serializer.toJson<String>(seats),
      'tickets': serializer.toJson<int?>(tickets),
      'qrText': serializer.toJson<String?>(qrText),
      'totalPaise': serializer.toJson<int?>(totalPaise),
      'pictureUrl': serializer.toJson<String?>(pictureUrl),
      'pictureId': serializer.toJson<String?>(pictureId),
      'ticketUrl': serializer.toJson<String?>(ticketUrl),
      'status': serializer.toJson<String>(status),
      'receivedAt': serializer.toJson<int>(receivedAt),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  ShowRow copyWith({
    String? id,
    String? app,
    String? bookingId,
    String? title,
    Value<String?> certificate = const Value.absent(),
    Value<String?> language = const Value.absent(),
    Value<String?> format = const Value.absent(),
    String? venue,
    Value<String?> screen = const Value.absent(),
    Value<String?> city = const Value.absent(),
    String? showDate,
    int? startMinute,
    Value<String?> seatClass = const Value.absent(),
    String? seats,
    Value<int?> tickets = const Value.absent(),
    Value<String?> qrText = const Value.absent(),
    Value<int?> totalPaise = const Value.absent(),
    Value<String?> pictureUrl = const Value.absent(),
    Value<String?> pictureId = const Value.absent(),
    Value<String?> ticketUrl = const Value.absent(),
    String? status,
    int? receivedAt,
    int? createdAt,
    int? updatedAt,
  }) => ShowRow(
    id: id ?? this.id,
    app: app ?? this.app,
    bookingId: bookingId ?? this.bookingId,
    title: title ?? this.title,
    certificate: certificate.present ? certificate.value : this.certificate,
    language: language.present ? language.value : this.language,
    format: format.present ? format.value : this.format,
    venue: venue ?? this.venue,
    screen: screen.present ? screen.value : this.screen,
    city: city.present ? city.value : this.city,
    showDate: showDate ?? this.showDate,
    startMinute: startMinute ?? this.startMinute,
    seatClass: seatClass.present ? seatClass.value : this.seatClass,
    seats: seats ?? this.seats,
    tickets: tickets.present ? tickets.value : this.tickets,
    qrText: qrText.present ? qrText.value : this.qrText,
    totalPaise: totalPaise.present ? totalPaise.value : this.totalPaise,
    pictureUrl: pictureUrl.present ? pictureUrl.value : this.pictureUrl,
    pictureId: pictureId.present ? pictureId.value : this.pictureId,
    ticketUrl: ticketUrl.present ? ticketUrl.value : this.ticketUrl,
    status: status ?? this.status,
    receivedAt: receivedAt ?? this.receivedAt,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ShowRow copyWithCompanion(ShowsCompanion data) {
    return ShowRow(
      id: data.id.present ? data.id.value : this.id,
      app: data.app.present ? data.app.value : this.app,
      bookingId: data.bookingId.present ? data.bookingId.value : this.bookingId,
      title: data.title.present ? data.title.value : this.title,
      certificate: data.certificate.present ? data.certificate.value : this.certificate,
      language: data.language.present ? data.language.value : this.language,
      format: data.format.present ? data.format.value : this.format,
      venue: data.venue.present ? data.venue.value : this.venue,
      screen: data.screen.present ? data.screen.value : this.screen,
      city: data.city.present ? data.city.value : this.city,
      showDate: data.showDate.present ? data.showDate.value : this.showDate,
      startMinute: data.startMinute.present ? data.startMinute.value : this.startMinute,
      seatClass: data.seatClass.present ? data.seatClass.value : this.seatClass,
      seats: data.seats.present ? data.seats.value : this.seats,
      tickets: data.tickets.present ? data.tickets.value : this.tickets,
      qrText: data.qrText.present ? data.qrText.value : this.qrText,
      totalPaise: data.totalPaise.present ? data.totalPaise.value : this.totalPaise,
      pictureUrl: data.pictureUrl.present ? data.pictureUrl.value : this.pictureUrl,
      pictureId: data.pictureId.present ? data.pictureId.value : this.pictureId,
      ticketUrl: data.ticketUrl.present ? data.ticketUrl.value : this.ticketUrl,
      status: data.status.present ? data.status.value : this.status,
      receivedAt: data.receivedAt.present ? data.receivedAt.value : this.receivedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ShowRow(')
          ..write('id: $id, ')
          ..write('app: $app, ')
          ..write('bookingId: $bookingId, ')
          ..write('title: $title, ')
          ..write('certificate: $certificate, ')
          ..write('language: $language, ')
          ..write('format: $format, ')
          ..write('venue: $venue, ')
          ..write('screen: $screen, ')
          ..write('city: $city, ')
          ..write('showDate: $showDate, ')
          ..write('startMinute: $startMinute, ')
          ..write('seatClass: $seatClass, ')
          ..write('seats: $seats, ')
          ..write('tickets: $tickets, ')
          ..write('qrText: $qrText, ')
          ..write('totalPaise: $totalPaise, ')
          ..write('pictureUrl: $pictureUrl, ')
          ..write('pictureId: $pictureId, ')
          ..write('ticketUrl: $ticketUrl, ')
          ..write('status: $status, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    app,
    bookingId,
    title,
    certificate,
    language,
    format,
    venue,
    screen,
    city,
    showDate,
    startMinute,
    seatClass,
    seats,
    tickets,
    qrText,
    totalPaise,
    pictureUrl,
    pictureId,
    ticketUrl,
    status,
    receivedAt,
    createdAt,
    updatedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ShowRow &&
          other.id == this.id &&
          other.app == this.app &&
          other.bookingId == this.bookingId &&
          other.title == this.title &&
          other.certificate == this.certificate &&
          other.language == this.language &&
          other.format == this.format &&
          other.venue == this.venue &&
          other.screen == this.screen &&
          other.city == this.city &&
          other.showDate == this.showDate &&
          other.startMinute == this.startMinute &&
          other.seatClass == this.seatClass &&
          other.seats == this.seats &&
          other.tickets == this.tickets &&
          other.qrText == this.qrText &&
          other.totalPaise == this.totalPaise &&
          other.pictureUrl == this.pictureUrl &&
          other.pictureId == this.pictureId &&
          other.ticketUrl == this.ticketUrl &&
          other.status == this.status &&
          other.receivedAt == this.receivedAt &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ShowsCompanion extends UpdateCompanion<ShowRow> {
  final Value<String> id;
  final Value<String> app;
  final Value<String> bookingId;
  final Value<String> title;
  final Value<String?> certificate;
  final Value<String?> language;
  final Value<String?> format;
  final Value<String> venue;
  final Value<String?> screen;
  final Value<String?> city;
  final Value<String> showDate;
  final Value<int> startMinute;
  final Value<String?> seatClass;
  final Value<String> seats;
  final Value<int?> tickets;
  final Value<String?> qrText;
  final Value<int?> totalPaise;
  final Value<String?> pictureUrl;
  final Value<String?> pictureId;
  final Value<String?> ticketUrl;
  final Value<String> status;
  final Value<int> receivedAt;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const ShowsCompanion({
    this.id = const Value.absent(),
    this.app = const Value.absent(),
    this.bookingId = const Value.absent(),
    this.title = const Value.absent(),
    this.certificate = const Value.absent(),
    this.language = const Value.absent(),
    this.format = const Value.absent(),
    this.venue = const Value.absent(),
    this.screen = const Value.absent(),
    this.city = const Value.absent(),
    this.showDate = const Value.absent(),
    this.startMinute = const Value.absent(),
    this.seatClass = const Value.absent(),
    this.seats = const Value.absent(),
    this.tickets = const Value.absent(),
    this.qrText = const Value.absent(),
    this.totalPaise = const Value.absent(),
    this.pictureUrl = const Value.absent(),
    this.pictureId = const Value.absent(),
    this.ticketUrl = const Value.absent(),
    this.status = const Value.absent(),
    this.receivedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ShowsCompanion.insert({
    required String id,
    required String app,
    required String bookingId,
    required String title,
    this.certificate = const Value.absent(),
    this.language = const Value.absent(),
    this.format = const Value.absent(),
    required String venue,
    this.screen = const Value.absent(),
    this.city = const Value.absent(),
    required String showDate,
    required int startMinute,
    this.seatClass = const Value.absent(),
    required String seats,
    this.tickets = const Value.absent(),
    this.qrText = const Value.absent(),
    this.totalPaise = const Value.absent(),
    this.pictureUrl = const Value.absent(),
    this.pictureId = const Value.absent(),
    this.ticketUrl = const Value.absent(),
    required String status,
    required int receivedAt,
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       app = Value(app),
       bookingId = Value(bookingId),
       title = Value(title),
       venue = Value(venue),
       showDate = Value(showDate),
       startMinute = Value(startMinute),
       seats = Value(seats),
       status = Value(status),
       receivedAt = Value(receivedAt),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<ShowRow> custom({
    Expression<String>? id,
    Expression<String>? app,
    Expression<String>? bookingId,
    Expression<String>? title,
    Expression<String>? certificate,
    Expression<String>? language,
    Expression<String>? format,
    Expression<String>? venue,
    Expression<String>? screen,
    Expression<String>? city,
    Expression<String>? showDate,
    Expression<int>? startMinute,
    Expression<String>? seatClass,
    Expression<String>? seats,
    Expression<int>? tickets,
    Expression<String>? qrText,
    Expression<int>? totalPaise,
    Expression<String>? pictureUrl,
    Expression<String>? pictureId,
    Expression<String>? ticketUrl,
    Expression<String>? status,
    Expression<int>? receivedAt,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (app != null) 'app': app,
      if (bookingId != null) 'booking_id': bookingId,
      if (title != null) 'title': title,
      if (certificate != null) 'certificate': certificate,
      if (language != null) 'language': language,
      if (format != null) 'format': format,
      if (venue != null) 'venue': venue,
      if (screen != null) 'screen': screen,
      if (city != null) 'city': city,
      if (showDate != null) 'show_date': showDate,
      if (startMinute != null) 'start_minute': startMinute,
      if (seatClass != null) 'seat_class': seatClass,
      if (seats != null) 'seats': seats,
      if (tickets != null) 'tickets': tickets,
      if (qrText != null) 'qr_text': qrText,
      if (totalPaise != null) 'total_paise': totalPaise,
      if (pictureUrl != null) 'picture_url': pictureUrl,
      if (pictureId != null) 'picture_id': pictureId,
      if (ticketUrl != null) 'ticket_url': ticketUrl,
      if (status != null) 'status': status,
      if (receivedAt != null) 'received_at': receivedAt,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ShowsCompanion copyWith({
    Value<String>? id,
    Value<String>? app,
    Value<String>? bookingId,
    Value<String>? title,
    Value<String?>? certificate,
    Value<String?>? language,
    Value<String?>? format,
    Value<String>? venue,
    Value<String?>? screen,
    Value<String?>? city,
    Value<String>? showDate,
    Value<int>? startMinute,
    Value<String?>? seatClass,
    Value<String>? seats,
    Value<int?>? tickets,
    Value<String?>? qrText,
    Value<int?>? totalPaise,
    Value<String?>? pictureUrl,
    Value<String?>? pictureId,
    Value<String?>? ticketUrl,
    Value<String>? status,
    Value<int>? receivedAt,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return ShowsCompanion(
      id: id ?? this.id,
      app: app ?? this.app,
      bookingId: bookingId ?? this.bookingId,
      title: title ?? this.title,
      certificate: certificate ?? this.certificate,
      language: language ?? this.language,
      format: format ?? this.format,
      venue: venue ?? this.venue,
      screen: screen ?? this.screen,
      city: city ?? this.city,
      showDate: showDate ?? this.showDate,
      startMinute: startMinute ?? this.startMinute,
      seatClass: seatClass ?? this.seatClass,
      seats: seats ?? this.seats,
      tickets: tickets ?? this.tickets,
      qrText: qrText ?? this.qrText,
      totalPaise: totalPaise ?? this.totalPaise,
      pictureUrl: pictureUrl ?? this.pictureUrl,
      pictureId: pictureId ?? this.pictureId,
      ticketUrl: ticketUrl ?? this.ticketUrl,
      status: status ?? this.status,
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
    if (app.present) {
      map['app'] = Variable<String>(app.value);
    }
    if (bookingId.present) {
      map['booking_id'] = Variable<String>(bookingId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (certificate.present) {
      map['certificate'] = Variable<String>(certificate.value);
    }
    if (language.present) {
      map['language'] = Variable<String>(language.value);
    }
    if (format.present) {
      map['format'] = Variable<String>(format.value);
    }
    if (venue.present) {
      map['venue'] = Variable<String>(venue.value);
    }
    if (screen.present) {
      map['screen'] = Variable<String>(screen.value);
    }
    if (city.present) {
      map['city'] = Variable<String>(city.value);
    }
    if (showDate.present) {
      map['show_date'] = Variable<String>(showDate.value);
    }
    if (startMinute.present) {
      map['start_minute'] = Variable<int>(startMinute.value);
    }
    if (seatClass.present) {
      map['seat_class'] = Variable<String>(seatClass.value);
    }
    if (seats.present) {
      map['seats'] = Variable<String>(seats.value);
    }
    if (tickets.present) {
      map['tickets'] = Variable<int>(tickets.value);
    }
    if (qrText.present) {
      map['qr_text'] = Variable<String>(qrText.value);
    }
    if (totalPaise.present) {
      map['total_paise'] = Variable<int>(totalPaise.value);
    }
    if (pictureUrl.present) {
      map['picture_url'] = Variable<String>(pictureUrl.value);
    }
    if (pictureId.present) {
      map['picture_id'] = Variable<String>(pictureId.value);
    }
    if (ticketUrl.present) {
      map['ticket_url'] = Variable<String>(ticketUrl.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (receivedAt.present) {
      map['received_at'] = Variable<int>(receivedAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ShowsCompanion(')
          ..write('id: $id, ')
          ..write('app: $app, ')
          ..write('bookingId: $bookingId, ')
          ..write('title: $title, ')
          ..write('certificate: $certificate, ')
          ..write('language: $language, ')
          ..write('format: $format, ')
          ..write('venue: $venue, ')
          ..write('screen: $screen, ')
          ..write('city: $city, ')
          ..write('showDate: $showDate, ')
          ..write('startMinute: $startMinute, ')
          ..write('seatClass: $seatClass, ')
          ..write('seats: $seats, ')
          ..write('tickets: $tickets, ')
          ..write('qrText: $qrText, ')
          ..write('totalPaise: $totalPaise, ')
          ..write('pictureUrl: $pictureUrl, ')
          ..write('pictureId: $pictureId, ')
          ..write('ticketUrl: $ticketUrl, ')
          ..write('status: $status, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $NotesTable extends Notes with TableInfo<$NotesTable, NoteRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NotesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    check: () => kind.isIn(const ['text', 'checklist']),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colourMeta = const VerificationMeta('colour');
  @override
  late final GeneratedColumn<String> colour = GeneratedColumn<String>(
    'colour',
    aliasedName,
    false,
    check: () =>
        colour.isIn(const ['sand', 'mint', 'sky', 'rose', 'lilac', 'lemon']) |
        const CustomExpression<bool>("colour GLOB '#[0-9A-F][0-9A-F][0-9A-F][0-9A-F][0-9A-F][0-9A-F]'"),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pinnedMeta = const VerificationMeta('pinned');
  @override
  late final GeneratedColumn<bool> pinned = GeneratedColumn<bool>(
    'pinned',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("pinned" IN (0, 1))'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, title, kind, body, colour, pinned, createdAt, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'notes';
  @override
  VerificationContext validateIntegrity(Insertable<NoteRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('title')) {
      context.handle(_titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(_kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('body')) {
      context.handle(_bodyMeta, body.isAcceptableOrUnknown(data['body']!, _bodyMeta));
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('colour')) {
      context.handle(_colourMeta, colour.isAcceptableOrUnknown(data['colour']!, _colourMeta));
    } else if (isInserting) {
      context.missing(_colourMeta);
    }
    if (data.containsKey('pinned')) {
      context.handle(_pinnedMeta, pinned.isAcceptableOrUnknown(data['pinned']!, _pinnedMeta));
    } else if (isInserting) {
      context.missing(_pinnedMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta, updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  NoteRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NoteRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      title: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      kind: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      body: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}body'])!,
      colour: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}colour'])!,
      pinned: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}pinned'])!,
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $NotesTable createAlias(String alias) {
    return $NotesTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class NoteRow extends DataClass implements Insertable<NoteRow> {
  final String id;

  /// Empty when none was given.
  final String title;

  /// text or checklist (mockup 8b's switch).
  final String kind;

  /// A text note's words; empty for a checklist, whose rows are note items.
  final String body;

  /// One of the planner's six note colours, or any other as "#22D3EE".
  final String colour;
  final bool pinned;

  /// UTC milliseconds. Pinning a note does not change [updatedAt]: notes are
  /// listed by when they were last edited.
  final int createdAt;
  final int updatedAt;
  const NoteRow({
    required this.id,
    required this.title,
    required this.kind,
    required this.body,
    required this.colour,
    required this.pinned,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    map['kind'] = Variable<String>(kind);
    map['body'] = Variable<String>(body);
    map['colour'] = Variable<String>(colour);
    map['pinned'] = Variable<bool>(pinned);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  NotesCompanion toCompanion(bool nullToAbsent) {
    return NotesCompanion(
      id: Value(id),
      title: Value(title),
      kind: Value(kind),
      body: Value(body),
      colour: Value(colour),
      pinned: Value(pinned),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory NoteRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NoteRow(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      kind: serializer.fromJson<String>(json['kind']),
      body: serializer.fromJson<String>(json['body']),
      colour: serializer.fromJson<String>(json['colour']),
      pinned: serializer.fromJson<bool>(json['pinned']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'kind': serializer.toJson<String>(kind),
      'body': serializer.toJson<String>(body),
      'colour': serializer.toJson<String>(colour),
      'pinned': serializer.toJson<bool>(pinned),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  NoteRow copyWith({
    String? id,
    String? title,
    String? kind,
    String? body,
    String? colour,
    bool? pinned,
    int? createdAt,
    int? updatedAt,
  }) => NoteRow(
    id: id ?? this.id,
    title: title ?? this.title,
    kind: kind ?? this.kind,
    body: body ?? this.body,
    colour: colour ?? this.colour,
    pinned: pinned ?? this.pinned,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  NoteRow copyWithCompanion(NotesCompanion data) {
    return NoteRow(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      kind: data.kind.present ? data.kind.value : this.kind,
      body: data.body.present ? data.body.value : this.body,
      colour: data.colour.present ? data.colour.value : this.colour,
      pinned: data.pinned.present ? data.pinned.value : this.pinned,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NoteRow(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('kind: $kind, ')
          ..write('body: $body, ')
          ..write('colour: $colour, ')
          ..write('pinned: $pinned, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, title, kind, body, colour, pinned, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NoteRow &&
          other.id == this.id &&
          other.title == this.title &&
          other.kind == this.kind &&
          other.body == this.body &&
          other.colour == this.colour &&
          other.pinned == this.pinned &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class NotesCompanion extends UpdateCompanion<NoteRow> {
  final Value<String> id;
  final Value<String> title;
  final Value<String> kind;
  final Value<String> body;
  final Value<String> colour;
  final Value<bool> pinned;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const NotesCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.kind = const Value.absent(),
    this.body = const Value.absent(),
    this.colour = const Value.absent(),
    this.pinned = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NotesCompanion.insert({
    required String id,
    required String title,
    required String kind,
    required String body,
    required String colour,
    required bool pinned,
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       kind = Value(kind),
       body = Value(body),
       colour = Value(colour),
       pinned = Value(pinned),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<NoteRow> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<String>? kind,
    Expression<String>? body,
    Expression<String>? colour,
    Expression<bool>? pinned,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (kind != null) 'kind': kind,
      if (body != null) 'body': body,
      if (colour != null) 'colour': colour,
      if (pinned != null) 'pinned': pinned,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NotesCompanion copyWith({
    Value<String>? id,
    Value<String>? title,
    Value<String>? kind,
    Value<String>? body,
    Value<String>? colour,
    Value<bool>? pinned,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return NotesCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      kind: kind ?? this.kind,
      body: body ?? this.body,
      colour: colour ?? this.colour,
      pinned: pinned ?? this.pinned,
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
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (colour.present) {
      map['colour'] = Variable<String>(colour.value);
    }
    if (pinned.present) {
      map['pinned'] = Variable<bool>(pinned.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NotesCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('kind: $kind, ')
          ..write('body: $body, ')
          ..write('colour: $colour, ')
          ..write('pinned: $pinned, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $NoteItemsTable extends NoteItems with TableInfo<$NoteItemsTable, NoteItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NoteItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _noteIdMeta = const VerificationMeta('noteId');
  @override
  late final GeneratedColumn<String> noteId = GeneratedColumn<String>(
    'note_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES notes (id) ON DELETE CASCADE'),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta('position');
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    check: () => ComparableExpr(position).isBiggerOrEqualValue(0),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemTextMeta = const VerificationMeta('itemText');
  @override
  late final GeneratedColumn<String> itemText = GeneratedColumn<String>(
    'item_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _doneMeta = const VerificationMeta('done');
  @override
  late final GeneratedColumn<bool> done = GeneratedColumn<bool>(
    'done',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("done" IN (0, 1))'),
  );
  @override
  List<GeneratedColumn> get $columns => [noteId, position, itemText, done];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'note_items';
  @override
  VerificationContext validateIntegrity(Insertable<NoteItemRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('note_id')) {
      context.handle(_noteIdMeta, noteId.isAcceptableOrUnknown(data['note_id']!, _noteIdMeta));
    } else if (isInserting) {
      context.missing(_noteIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(_positionMeta, position.isAcceptableOrUnknown(data['position']!, _positionMeta));
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('item_text')) {
      context.handle(_itemTextMeta, itemText.isAcceptableOrUnknown(data['item_text']!, _itemTextMeta));
    } else if (isInserting) {
      context.missing(_itemTextMeta);
    }
    if (data.containsKey('done')) {
      context.handle(_doneMeta, done.isAcceptableOrUnknown(data['done']!, _doneMeta));
    } else if (isInserting) {
      context.missing(_doneMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {noteId, position};
  @override
  NoteItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NoteItemRow(
      noteId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}note_id'])!,
      position: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}position'])!,
      itemText: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}item_text'])!,
      done: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}done'])!,
    );
  }

  @override
  $NoteItemsTable createAlias(String alias) {
    return $NoteItemsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class NoteItemRow extends DataClass implements Insertable<NoteItemRow> {
  final String noteId;

  /// 0 for the first row.
  final int position;
  final String itemText;
  final bool done;
  const NoteItemRow({required this.noteId, required this.position, required this.itemText, required this.done});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['note_id'] = Variable<String>(noteId);
    map['position'] = Variable<int>(position);
    map['item_text'] = Variable<String>(itemText);
    map['done'] = Variable<bool>(done);
    return map;
  }

  NoteItemsCompanion toCompanion(bool nullToAbsent) {
    return NoteItemsCompanion(
      noteId: Value(noteId),
      position: Value(position),
      itemText: Value(itemText),
      done: Value(done),
    );
  }

  factory NoteItemRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NoteItemRow(
      noteId: serializer.fromJson<String>(json['noteId']),
      position: serializer.fromJson<int>(json['position']),
      itemText: serializer.fromJson<String>(json['itemText']),
      done: serializer.fromJson<bool>(json['done']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'noteId': serializer.toJson<String>(noteId),
      'position': serializer.toJson<int>(position),
      'itemText': serializer.toJson<String>(itemText),
      'done': serializer.toJson<bool>(done),
    };
  }

  NoteItemRow copyWith({String? noteId, int? position, String? itemText, bool? done}) => NoteItemRow(
    noteId: noteId ?? this.noteId,
    position: position ?? this.position,
    itemText: itemText ?? this.itemText,
    done: done ?? this.done,
  );
  NoteItemRow copyWithCompanion(NoteItemsCompanion data) {
    return NoteItemRow(
      noteId: data.noteId.present ? data.noteId.value : this.noteId,
      position: data.position.present ? data.position.value : this.position,
      itemText: data.itemText.present ? data.itemText.value : this.itemText,
      done: data.done.present ? data.done.value : this.done,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NoteItemRow(')
          ..write('noteId: $noteId, ')
          ..write('position: $position, ')
          ..write('itemText: $itemText, ')
          ..write('done: $done')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(noteId, position, itemText, done);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NoteItemRow &&
          other.noteId == this.noteId &&
          other.position == this.position &&
          other.itemText == this.itemText &&
          other.done == this.done);
}

class NoteItemsCompanion extends UpdateCompanion<NoteItemRow> {
  final Value<String> noteId;
  final Value<int> position;
  final Value<String> itemText;
  final Value<bool> done;
  final Value<int> rowid;
  const NoteItemsCompanion({
    this.noteId = const Value.absent(),
    this.position = const Value.absent(),
    this.itemText = const Value.absent(),
    this.done = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NoteItemsCompanion.insert({
    required String noteId,
    required int position,
    required String itemText,
    required bool done,
    this.rowid = const Value.absent(),
  }) : noteId = Value(noteId),
       position = Value(position),
       itemText = Value(itemText),
       done = Value(done);
  static Insertable<NoteItemRow> custom({
    Expression<String>? noteId,
    Expression<int>? position,
    Expression<String>? itemText,
    Expression<bool>? done,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (noteId != null) 'note_id': noteId,
      if (position != null) 'position': position,
      if (itemText != null) 'item_text': itemText,
      if (done != null) 'done': done,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NoteItemsCompanion copyWith({
    Value<String>? noteId,
    Value<int>? position,
    Value<String>? itemText,
    Value<bool>? done,
    Value<int>? rowid,
  }) {
    return NoteItemsCompanion(
      noteId: noteId ?? this.noteId,
      position: position ?? this.position,
      itemText: itemText ?? this.itemText,
      done: done ?? this.done,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (noteId.present) {
      map['note_id'] = Variable<String>(noteId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (itemText.present) {
      map['item_text'] = Variable<String>(itemText.value);
    }
    if (done.present) {
      map['done'] = Variable<bool>(done.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NoteItemsCompanion(')
          ..write('noteId: $noteId, ')
          ..write('position: $position, ')
          ..write('itemText: $itemText, ')
          ..write('done: $done, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TasksTable extends Tasks with TableInfo<$TasksTable, TaskRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TasksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _detailsMeta = const VerificationMeta('details');
  @override
  late final GeneratedColumn<String> details = GeneratedColumn<String>(
    'details',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dueDateMeta = const VerificationMeta('dueDate');
  @override
  late final GeneratedColumn<String> dueDate = GeneratedColumn<String>(
    'due_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dueMinuteMeta = const VerificationMeta('dueMinute');
  @override
  late final GeneratedColumn<int> dueMinute = GeneratedColumn<int>(
    'due_minute',
    aliasedName,
    true,
    check: () => ComparableExpr(dueMinute).isBetweenValues(0, 1439),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _remindMeta = const VerificationMeta('remind');
  @override
  late final GeneratedColumn<String> remind = GeneratedColumn<String>(
    'remind',
    aliasedName,
    true,
    check: () => remind.isIn(const ['at_time', '10_min', '1_hour']),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _repeatMeta = const VerificationMeta('repeat');
  @override
  late final GeneratedColumn<String> repeat = GeneratedColumn<String>(
    'repeat',
    aliasedName,
    false,
    check: () => repeat.isIn(const ['none', 'daily', 'weekly', 'monthly', 'yearly', 'days', 'months']),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _repeatEveryMeta = const VerificationMeta('repeatEvery');
  @override
  late final GeneratedColumn<int> repeatEvery = GeneratedColumn<int>(
    'repeat_every',
    aliasedName,
    true,
    check: () => ComparableExpr(repeatEvery).isBiggerThanValue(0),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _repeatDayMeta = const VerificationMeta('repeatDay');
  @override
  late final GeneratedColumn<int> repeatDay = GeneratedColumn<int>(
    'repeat_day',
    aliasedName,
    true,
    check: () => ComparableExpr(repeatDay).isBetweenValues(1, 31),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _doneAtMeta = const VerificationMeta('doneAt');
  @override
  late final GeneratedColumn<int> doneAt = GeneratedColumn<int>(
    'done_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _amountPaiseMeta = const VerificationMeta('amountPaise');
  @override
  late final GeneratedColumn<int> amountPaise = GeneratedColumn<int>(
    'amount_paise',
    aliasedName,
    true,
    check: () => ComparableExpr(amountPaise).isBiggerThanValue(0),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta('categoryId');
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _expenseIdMeta = const VerificationMeta('expenseId');
  @override
  late final GeneratedColumn<String> expenseId = GeneratedColumn<String>(
    'expense_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _shopKeyMeta = const VerificationMeta('shopKey');
  @override
  late final GeneratedColumn<String> shopKey = GeneratedColumn<String>(
    'shop_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _amountVariesMeta = const VerificationMeta('amountVaries');
  @override
  late final GeneratedColumn<bool> amountVaries = GeneratedColumn<bool>(
    'amount_varies',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("amount_varies" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _paidPaiseMeta = const VerificationMeta('paidPaise');
  @override
  late final GeneratedColumn<int> paidPaise = GeneratedColumn<int>(
    'paid_paise',
    aliasedName,
    true,
    check: () => ComparableExpr(paidPaise).isBiggerThanValue(0),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _earlierPaiseMeta = const VerificationMeta('earlierPaise');
  @override
  late final GeneratedColumn<String> earlierPaise = GeneratedColumn<String>(
    'earlier_paise',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _repeatOfMeta = const VerificationMeta('repeatOf');
  @override
  late final GeneratedColumn<String> repeatOf = GeneratedColumn<String>(
    'repeat_of',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    details,
    dueDate,
    dueMinute,
    remind,
    repeat,
    repeatEvery,
    repeatDay,
    doneAt,
    amountPaise,
    categoryId,
    expenseId,
    shopKey,
    amountVaries,
    paidPaise,
    earlierPaise,
    repeatOf,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tasks';
  @override
  VerificationContext validateIntegrity(Insertable<TaskRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('title')) {
      context.handle(_titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('details')) {
      context.handle(_detailsMeta, details.isAcceptableOrUnknown(data['details']!, _detailsMeta));
    } else if (isInserting) {
      context.missing(_detailsMeta);
    }
    if (data.containsKey('due_date')) {
      context.handle(_dueDateMeta, dueDate.isAcceptableOrUnknown(data['due_date']!, _dueDateMeta));
    } else if (isInserting) {
      context.missing(_dueDateMeta);
    }
    if (data.containsKey('due_minute')) {
      context.handle(_dueMinuteMeta, dueMinute.isAcceptableOrUnknown(data['due_minute']!, _dueMinuteMeta));
    }
    if (data.containsKey('remind')) {
      context.handle(_remindMeta, remind.isAcceptableOrUnknown(data['remind']!, _remindMeta));
    }
    if (data.containsKey('repeat')) {
      context.handle(_repeatMeta, repeat.isAcceptableOrUnknown(data['repeat']!, _repeatMeta));
    } else if (isInserting) {
      context.missing(_repeatMeta);
    }
    if (data.containsKey('repeat_every')) {
      context.handle(_repeatEveryMeta, repeatEvery.isAcceptableOrUnknown(data['repeat_every']!, _repeatEveryMeta));
    }
    if (data.containsKey('repeat_day')) {
      context.handle(_repeatDayMeta, repeatDay.isAcceptableOrUnknown(data['repeat_day']!, _repeatDayMeta));
    }
    if (data.containsKey('done_at')) {
      context.handle(_doneAtMeta, doneAt.isAcceptableOrUnknown(data['done_at']!, _doneAtMeta));
    }
    if (data.containsKey('amount_paise')) {
      context.handle(_amountPaiseMeta, amountPaise.isAcceptableOrUnknown(data['amount_paise']!, _amountPaiseMeta));
    }
    if (data.containsKey('category_id')) {
      context.handle(_categoryIdMeta, categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta));
    }
    if (data.containsKey('expense_id')) {
      context.handle(_expenseIdMeta, expenseId.isAcceptableOrUnknown(data['expense_id']!, _expenseIdMeta));
    }
    if (data.containsKey('shop_key')) {
      context.handle(_shopKeyMeta, shopKey.isAcceptableOrUnknown(data['shop_key']!, _shopKeyMeta));
    }
    if (data.containsKey('amount_varies')) {
      context.handle(_amountVariesMeta, amountVaries.isAcceptableOrUnknown(data['amount_varies']!, _amountVariesMeta));
    }
    if (data.containsKey('paid_paise')) {
      context.handle(_paidPaiseMeta, paidPaise.isAcceptableOrUnknown(data['paid_paise']!, _paidPaiseMeta));
    }
    if (data.containsKey('earlier_paise')) {
      context.handle(_earlierPaiseMeta, earlierPaise.isAcceptableOrUnknown(data['earlier_paise']!, _earlierPaiseMeta));
    }
    if (data.containsKey('repeat_of')) {
      context.handle(_repeatOfMeta, repeatOf.isAcceptableOrUnknown(data['repeat_of']!, _repeatOfMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta, updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TaskRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TaskRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      title: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      details: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}details'])!,
      dueDate: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}due_date'])!,
      dueMinute: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}due_minute']),
      remind: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}remind']),
      repeat: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}repeat'])!,
      repeatEvery: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}repeat_every']),
      repeatDay: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}repeat_day']),
      doneAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}done_at']),
      amountPaise: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}amount_paise']),
      categoryId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}category_id']),
      expenseId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}expense_id']),
      shopKey: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}shop_key']),
      amountVaries: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}amount_varies'])!,
      paidPaise: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}paid_paise']),
      earlierPaise: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}earlier_paise']),
      repeatOf: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}repeat_of']),
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $TasksTable createAlias(String alias) {
    return $TasksTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class TaskRow extends DataClass implements Insertable<TaskRow> {
  final String id;
  final String title;

  /// Empty when none were given.
  final String details;

  /// The day it is due, yyyy-mm-dd.
  final String dueDate;

  /// The time, in minutes after midnight; null for any time that day.
  final int? dueMinute;

  /// at_time, 10_min or 1_hour before the time; null for no reminder. Only
  /// a task with a time has one.
  final String? remind;

  /// none, daily, weekly, monthly, yearly, or every so many days or months.
  final String repeat;

  /// How many days or months; null for the other repeats.
  final int? repeatEvery;

  /// The day of the month a monthly or yearly task keeps, so the 31st comes
  /// back after a shorter month; null otherwise.
  final int? repeatDay;

  /// When it was ticked, UTC milliseconds; null while it is open.
  final int? doneAt;

  /// What a payment is expected to cost, in paise; null for a task.
  final int? amountPaise;

  /// The expense category a payment was last saved with. Not a foreign key:
  /// a category removed since shows the plain ₹ icon.
  final String? categoryId;

  /// The expense that closed a payment; on an open one, the expense that
  /// closes it once saved. Not a foreign key: it is noted before the expense
  /// is saved.
  final String? expenseId;

  /// The shop a payment is paid to, learnt when the owner said "Yes": its
  /// Paid to name, capitals and spaces ignored (Phase 12, part 1, PR B).
  final String? shopKey;

  /// The owner said a payment of another amount was this one: its amount
  /// changes, so the next one at its shop is not asked about.
  final bool amountVaries;

  /// For a closed payment: what was paid, when that is not [amountPaise].
  final int? paidPaise;

  /// What was paid before a payment was added from "Repeat?", oldest first,
  /// in paise with commas between (Phase 12, part 1, PR C). With what is paid
  /// after, it gives the usual amount of one whose amount changes.
  final String? earlierPaise;

  /// For a done copy of a repeating task, the task it came from. Not a
  /// foreign key: the copy stays in Completed if that task is deleted.
  final String? repeatOf;

  /// UTC milliseconds.
  final int createdAt;
  final int updatedAt;
  const TaskRow({
    required this.id,
    required this.title,
    required this.details,
    required this.dueDate,
    this.dueMinute,
    this.remind,
    required this.repeat,
    this.repeatEvery,
    this.repeatDay,
    this.doneAt,
    this.amountPaise,
    this.categoryId,
    this.expenseId,
    this.shopKey,
    required this.amountVaries,
    this.paidPaise,
    this.earlierPaise,
    this.repeatOf,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    map['details'] = Variable<String>(details);
    map['due_date'] = Variable<String>(dueDate);
    if (!nullToAbsent || dueMinute != null) {
      map['due_minute'] = Variable<int>(dueMinute);
    }
    if (!nullToAbsent || remind != null) {
      map['remind'] = Variable<String>(remind);
    }
    map['repeat'] = Variable<String>(repeat);
    if (!nullToAbsent || repeatEvery != null) {
      map['repeat_every'] = Variable<int>(repeatEvery);
    }
    if (!nullToAbsent || repeatDay != null) {
      map['repeat_day'] = Variable<int>(repeatDay);
    }
    if (!nullToAbsent || doneAt != null) {
      map['done_at'] = Variable<int>(doneAt);
    }
    if (!nullToAbsent || amountPaise != null) {
      map['amount_paise'] = Variable<int>(amountPaise);
    }
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    if (!nullToAbsent || expenseId != null) {
      map['expense_id'] = Variable<String>(expenseId);
    }
    if (!nullToAbsent || shopKey != null) {
      map['shop_key'] = Variable<String>(shopKey);
    }
    map['amount_varies'] = Variable<bool>(amountVaries);
    if (!nullToAbsent || paidPaise != null) {
      map['paid_paise'] = Variable<int>(paidPaise);
    }
    if (!nullToAbsent || earlierPaise != null) {
      map['earlier_paise'] = Variable<String>(earlierPaise);
    }
    if (!nullToAbsent || repeatOf != null) {
      map['repeat_of'] = Variable<String>(repeatOf);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  TasksCompanion toCompanion(bool nullToAbsent) {
    return TasksCompanion(
      id: Value(id),
      title: Value(title),
      details: Value(details),
      dueDate: Value(dueDate),
      dueMinute: dueMinute == null && nullToAbsent ? const Value.absent() : Value(dueMinute),
      remind: remind == null && nullToAbsent ? const Value.absent() : Value(remind),
      repeat: Value(repeat),
      repeatEvery: repeatEvery == null && nullToAbsent ? const Value.absent() : Value(repeatEvery),
      repeatDay: repeatDay == null && nullToAbsent ? const Value.absent() : Value(repeatDay),
      doneAt: doneAt == null && nullToAbsent ? const Value.absent() : Value(doneAt),
      amountPaise: amountPaise == null && nullToAbsent ? const Value.absent() : Value(amountPaise),
      categoryId: categoryId == null && nullToAbsent ? const Value.absent() : Value(categoryId),
      expenseId: expenseId == null && nullToAbsent ? const Value.absent() : Value(expenseId),
      shopKey: shopKey == null && nullToAbsent ? const Value.absent() : Value(shopKey),
      amountVaries: Value(amountVaries),
      paidPaise: paidPaise == null && nullToAbsent ? const Value.absent() : Value(paidPaise),
      earlierPaise: earlierPaise == null && nullToAbsent ? const Value.absent() : Value(earlierPaise),
      repeatOf: repeatOf == null && nullToAbsent ? const Value.absent() : Value(repeatOf),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory TaskRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TaskRow(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      details: serializer.fromJson<String>(json['details']),
      dueDate: serializer.fromJson<String>(json['dueDate']),
      dueMinute: serializer.fromJson<int?>(json['dueMinute']),
      remind: serializer.fromJson<String?>(json['remind']),
      repeat: serializer.fromJson<String>(json['repeat']),
      repeatEvery: serializer.fromJson<int?>(json['repeatEvery']),
      repeatDay: serializer.fromJson<int?>(json['repeatDay']),
      doneAt: serializer.fromJson<int?>(json['doneAt']),
      amountPaise: serializer.fromJson<int?>(json['amountPaise']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      expenseId: serializer.fromJson<String?>(json['expenseId']),
      shopKey: serializer.fromJson<String?>(json['shopKey']),
      amountVaries: serializer.fromJson<bool>(json['amountVaries']),
      paidPaise: serializer.fromJson<int?>(json['paidPaise']),
      earlierPaise: serializer.fromJson<String?>(json['earlierPaise']),
      repeatOf: serializer.fromJson<String?>(json['repeatOf']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'details': serializer.toJson<String>(details),
      'dueDate': serializer.toJson<String>(dueDate),
      'dueMinute': serializer.toJson<int?>(dueMinute),
      'remind': serializer.toJson<String?>(remind),
      'repeat': serializer.toJson<String>(repeat),
      'repeatEvery': serializer.toJson<int?>(repeatEvery),
      'repeatDay': serializer.toJson<int?>(repeatDay),
      'doneAt': serializer.toJson<int?>(doneAt),
      'amountPaise': serializer.toJson<int?>(amountPaise),
      'categoryId': serializer.toJson<String?>(categoryId),
      'expenseId': serializer.toJson<String?>(expenseId),
      'shopKey': serializer.toJson<String?>(shopKey),
      'amountVaries': serializer.toJson<bool>(amountVaries),
      'paidPaise': serializer.toJson<int?>(paidPaise),
      'earlierPaise': serializer.toJson<String?>(earlierPaise),
      'repeatOf': serializer.toJson<String?>(repeatOf),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  TaskRow copyWith({
    String? id,
    String? title,
    String? details,
    String? dueDate,
    Value<int?> dueMinute = const Value.absent(),
    Value<String?> remind = const Value.absent(),
    String? repeat,
    Value<int?> repeatEvery = const Value.absent(),
    Value<int?> repeatDay = const Value.absent(),
    Value<int?> doneAt = const Value.absent(),
    Value<int?> amountPaise = const Value.absent(),
    Value<String?> categoryId = const Value.absent(),
    Value<String?> expenseId = const Value.absent(),
    Value<String?> shopKey = const Value.absent(),
    bool? amountVaries,
    Value<int?> paidPaise = const Value.absent(),
    Value<String?> earlierPaise = const Value.absent(),
    Value<String?> repeatOf = const Value.absent(),
    int? createdAt,
    int? updatedAt,
  }) => TaskRow(
    id: id ?? this.id,
    title: title ?? this.title,
    details: details ?? this.details,
    dueDate: dueDate ?? this.dueDate,
    dueMinute: dueMinute.present ? dueMinute.value : this.dueMinute,
    remind: remind.present ? remind.value : this.remind,
    repeat: repeat ?? this.repeat,
    repeatEvery: repeatEvery.present ? repeatEvery.value : this.repeatEvery,
    repeatDay: repeatDay.present ? repeatDay.value : this.repeatDay,
    doneAt: doneAt.present ? doneAt.value : this.doneAt,
    amountPaise: amountPaise.present ? amountPaise.value : this.amountPaise,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    expenseId: expenseId.present ? expenseId.value : this.expenseId,
    shopKey: shopKey.present ? shopKey.value : this.shopKey,
    amountVaries: amountVaries ?? this.amountVaries,
    paidPaise: paidPaise.present ? paidPaise.value : this.paidPaise,
    earlierPaise: earlierPaise.present ? earlierPaise.value : this.earlierPaise,
    repeatOf: repeatOf.present ? repeatOf.value : this.repeatOf,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  TaskRow copyWithCompanion(TasksCompanion data) {
    return TaskRow(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      details: data.details.present ? data.details.value : this.details,
      dueDate: data.dueDate.present ? data.dueDate.value : this.dueDate,
      dueMinute: data.dueMinute.present ? data.dueMinute.value : this.dueMinute,
      remind: data.remind.present ? data.remind.value : this.remind,
      repeat: data.repeat.present ? data.repeat.value : this.repeat,
      repeatEvery: data.repeatEvery.present ? data.repeatEvery.value : this.repeatEvery,
      repeatDay: data.repeatDay.present ? data.repeatDay.value : this.repeatDay,
      doneAt: data.doneAt.present ? data.doneAt.value : this.doneAt,
      amountPaise: data.amountPaise.present ? data.amountPaise.value : this.amountPaise,
      categoryId: data.categoryId.present ? data.categoryId.value : this.categoryId,
      expenseId: data.expenseId.present ? data.expenseId.value : this.expenseId,
      shopKey: data.shopKey.present ? data.shopKey.value : this.shopKey,
      amountVaries: data.amountVaries.present ? data.amountVaries.value : this.amountVaries,
      paidPaise: data.paidPaise.present ? data.paidPaise.value : this.paidPaise,
      earlierPaise: data.earlierPaise.present ? data.earlierPaise.value : this.earlierPaise,
      repeatOf: data.repeatOf.present ? data.repeatOf.value : this.repeatOf,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TaskRow(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('details: $details, ')
          ..write('dueDate: $dueDate, ')
          ..write('dueMinute: $dueMinute, ')
          ..write('remind: $remind, ')
          ..write('repeat: $repeat, ')
          ..write('repeatEvery: $repeatEvery, ')
          ..write('repeatDay: $repeatDay, ')
          ..write('doneAt: $doneAt, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('categoryId: $categoryId, ')
          ..write('expenseId: $expenseId, ')
          ..write('shopKey: $shopKey, ')
          ..write('amountVaries: $amountVaries, ')
          ..write('paidPaise: $paidPaise, ')
          ..write('earlierPaise: $earlierPaise, ')
          ..write('repeatOf: $repeatOf, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    details,
    dueDate,
    dueMinute,
    remind,
    repeat,
    repeatEvery,
    repeatDay,
    doneAt,
    amountPaise,
    categoryId,
    expenseId,
    shopKey,
    amountVaries,
    paidPaise,
    earlierPaise,
    repeatOf,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TaskRow &&
          other.id == this.id &&
          other.title == this.title &&
          other.details == this.details &&
          other.dueDate == this.dueDate &&
          other.dueMinute == this.dueMinute &&
          other.remind == this.remind &&
          other.repeat == this.repeat &&
          other.repeatEvery == this.repeatEvery &&
          other.repeatDay == this.repeatDay &&
          other.doneAt == this.doneAt &&
          other.amountPaise == this.amountPaise &&
          other.categoryId == this.categoryId &&
          other.expenseId == this.expenseId &&
          other.shopKey == this.shopKey &&
          other.amountVaries == this.amountVaries &&
          other.paidPaise == this.paidPaise &&
          other.earlierPaise == this.earlierPaise &&
          other.repeatOf == this.repeatOf &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class TasksCompanion extends UpdateCompanion<TaskRow> {
  final Value<String> id;
  final Value<String> title;
  final Value<String> details;
  final Value<String> dueDate;
  final Value<int?> dueMinute;
  final Value<String?> remind;
  final Value<String> repeat;
  final Value<int?> repeatEvery;
  final Value<int?> repeatDay;
  final Value<int?> doneAt;
  final Value<int?> amountPaise;
  final Value<String?> categoryId;
  final Value<String?> expenseId;
  final Value<String?> shopKey;
  final Value<bool> amountVaries;
  final Value<int?> paidPaise;
  final Value<String?> earlierPaise;
  final Value<String?> repeatOf;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const TasksCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.details = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.dueMinute = const Value.absent(),
    this.remind = const Value.absent(),
    this.repeat = const Value.absent(),
    this.repeatEvery = const Value.absent(),
    this.repeatDay = const Value.absent(),
    this.doneAt = const Value.absent(),
    this.amountPaise = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.expenseId = const Value.absent(),
    this.shopKey = const Value.absent(),
    this.amountVaries = const Value.absent(),
    this.paidPaise = const Value.absent(),
    this.earlierPaise = const Value.absent(),
    this.repeatOf = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TasksCompanion.insert({
    required String id,
    required String title,
    required String details,
    required String dueDate,
    this.dueMinute = const Value.absent(),
    this.remind = const Value.absent(),
    required String repeat,
    this.repeatEvery = const Value.absent(),
    this.repeatDay = const Value.absent(),
    this.doneAt = const Value.absent(),
    this.amountPaise = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.expenseId = const Value.absent(),
    this.shopKey = const Value.absent(),
    this.amountVaries = const Value.absent(),
    this.paidPaise = const Value.absent(),
    this.earlierPaise = const Value.absent(),
    this.repeatOf = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       details = Value(details),
       dueDate = Value(dueDate),
       repeat = Value(repeat),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<TaskRow> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<String>? details,
    Expression<String>? dueDate,
    Expression<int>? dueMinute,
    Expression<String>? remind,
    Expression<String>? repeat,
    Expression<int>? repeatEvery,
    Expression<int>? repeatDay,
    Expression<int>? doneAt,
    Expression<int>? amountPaise,
    Expression<String>? categoryId,
    Expression<String>? expenseId,
    Expression<String>? shopKey,
    Expression<bool>? amountVaries,
    Expression<int>? paidPaise,
    Expression<String>? earlierPaise,
    Expression<String>? repeatOf,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (details != null) 'details': details,
      if (dueDate != null) 'due_date': dueDate,
      if (dueMinute != null) 'due_minute': dueMinute,
      if (remind != null) 'remind': remind,
      if (repeat != null) 'repeat': repeat,
      if (repeatEvery != null) 'repeat_every': repeatEvery,
      if (repeatDay != null) 'repeat_day': repeatDay,
      if (doneAt != null) 'done_at': doneAt,
      if (amountPaise != null) 'amount_paise': amountPaise,
      if (categoryId != null) 'category_id': categoryId,
      if (expenseId != null) 'expense_id': expenseId,
      if (shopKey != null) 'shop_key': shopKey,
      if (amountVaries != null) 'amount_varies': amountVaries,
      if (paidPaise != null) 'paid_paise': paidPaise,
      if (earlierPaise != null) 'earlier_paise': earlierPaise,
      if (repeatOf != null) 'repeat_of': repeatOf,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TasksCompanion copyWith({
    Value<String>? id,
    Value<String>? title,
    Value<String>? details,
    Value<String>? dueDate,
    Value<int?>? dueMinute,
    Value<String?>? remind,
    Value<String>? repeat,
    Value<int?>? repeatEvery,
    Value<int?>? repeatDay,
    Value<int?>? doneAt,
    Value<int?>? amountPaise,
    Value<String?>? categoryId,
    Value<String?>? expenseId,
    Value<String?>? shopKey,
    Value<bool>? amountVaries,
    Value<int?>? paidPaise,
    Value<String?>? earlierPaise,
    Value<String?>? repeatOf,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return TasksCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      details: details ?? this.details,
      dueDate: dueDate ?? this.dueDate,
      dueMinute: dueMinute ?? this.dueMinute,
      remind: remind ?? this.remind,
      repeat: repeat ?? this.repeat,
      repeatEvery: repeatEvery ?? this.repeatEvery,
      repeatDay: repeatDay ?? this.repeatDay,
      doneAt: doneAt ?? this.doneAt,
      amountPaise: amountPaise ?? this.amountPaise,
      categoryId: categoryId ?? this.categoryId,
      expenseId: expenseId ?? this.expenseId,
      shopKey: shopKey ?? this.shopKey,
      amountVaries: amountVaries ?? this.amountVaries,
      paidPaise: paidPaise ?? this.paidPaise,
      earlierPaise: earlierPaise ?? this.earlierPaise,
      repeatOf: repeatOf ?? this.repeatOf,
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
    if (details.present) {
      map['details'] = Variable<String>(details.value);
    }
    if (dueDate.present) {
      map['due_date'] = Variable<String>(dueDate.value);
    }
    if (dueMinute.present) {
      map['due_minute'] = Variable<int>(dueMinute.value);
    }
    if (remind.present) {
      map['remind'] = Variable<String>(remind.value);
    }
    if (repeat.present) {
      map['repeat'] = Variable<String>(repeat.value);
    }
    if (repeatEvery.present) {
      map['repeat_every'] = Variable<int>(repeatEvery.value);
    }
    if (repeatDay.present) {
      map['repeat_day'] = Variable<int>(repeatDay.value);
    }
    if (doneAt.present) {
      map['done_at'] = Variable<int>(doneAt.value);
    }
    if (amountPaise.present) {
      map['amount_paise'] = Variable<int>(amountPaise.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (expenseId.present) {
      map['expense_id'] = Variable<String>(expenseId.value);
    }
    if (shopKey.present) {
      map['shop_key'] = Variable<String>(shopKey.value);
    }
    if (amountVaries.present) {
      map['amount_varies'] = Variable<bool>(amountVaries.value);
    }
    if (paidPaise.present) {
      map['paid_paise'] = Variable<int>(paidPaise.value);
    }
    if (earlierPaise.present) {
      map['earlier_paise'] = Variable<String>(earlierPaise.value);
    }
    if (repeatOf.present) {
      map['repeat_of'] = Variable<String>(repeatOf.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TasksCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('details: $details, ')
          ..write('dueDate: $dueDate, ')
          ..write('dueMinute: $dueMinute, ')
          ..write('remind: $remind, ')
          ..write('repeat: $repeat, ')
          ..write('repeatEvery: $repeatEvery, ')
          ..write('repeatDay: $repeatDay, ')
          ..write('doneAt: $doneAt, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('categoryId: $categoryId, ')
          ..write('expenseId: $expenseId, ')
          ..write('shopKey: $shopKey, ')
          ..write('amountVaries: $amountVaries, ')
          ..write('paidPaise: $paidPaise, ')
          ..write('earlierPaise: $earlierPaise, ')
          ..write('repeatOf: $repeatOf, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PaymentRefusalsTable extends PaymentRefusals with TableInfo<$PaymentRefusalsTable, PaymentRefusal> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PaymentRefusalsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _expenseIdMeta = const VerificationMeta('expenseId');
  @override
  late final GeneratedColumn<String> expenseId = GeneratedColumn<String>(
    'expense_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [expenseId, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'payment_refusals';
  @override
  VerificationContext validateIntegrity(Insertable<PaymentRefusal> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('expense_id')) {
      context.handle(_expenseIdMeta, expenseId.isAcceptableOrUnknown(data['expense_id']!, _expenseIdMeta));
    } else if (isInserting) {
      context.missing(_expenseIdMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {expenseId};
  @override
  PaymentRefusal map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PaymentRefusal(
      expenseId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}expense_id'])!,
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $PaymentRefusalsTable createAlias(String alias) {
    return $PaymentRefusalsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class PaymentRefusal extends DataClass implements Insertable<PaymentRefusal> {
  /// Not a foreign key: `core/planner` owns this table, the ledger its own.
  final String expenseId;

  /// UTC milliseconds.
  final int createdAt;
  const PaymentRefusal({required this.expenseId, required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['expense_id'] = Variable<String>(expenseId);
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  PaymentRefusalsCompanion toCompanion(bool nullToAbsent) {
    return PaymentRefusalsCompanion(expenseId: Value(expenseId), createdAt: Value(createdAt));
  }

  factory PaymentRefusal.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PaymentRefusal(
      expenseId: serializer.fromJson<String>(json['expenseId']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'expenseId': serializer.toJson<String>(expenseId),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  PaymentRefusal copyWith({String? expenseId, int? createdAt}) =>
      PaymentRefusal(expenseId: expenseId ?? this.expenseId, createdAt: createdAt ?? this.createdAt);
  PaymentRefusal copyWithCompanion(PaymentRefusalsCompanion data) {
    return PaymentRefusal(
      expenseId: data.expenseId.present ? data.expenseId.value : this.expenseId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PaymentRefusal(')
          ..write('expenseId: $expenseId, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(expenseId, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PaymentRefusal && other.expenseId == this.expenseId && other.createdAt == this.createdAt);
}

class PaymentRefusalsCompanion extends UpdateCompanion<PaymentRefusal> {
  final Value<String> expenseId;
  final Value<int> createdAt;
  final Value<int> rowid;
  const PaymentRefusalsCompanion({
    this.expenseId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PaymentRefusalsCompanion.insert({
    required String expenseId,
    required int createdAt,
    this.rowid = const Value.absent(),
  }) : expenseId = Value(expenseId),
       createdAt = Value(createdAt);
  static Insertable<PaymentRefusal> custom({
    Expression<String>? expenseId,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (expenseId != null) 'expense_id': expenseId,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PaymentRefusalsCompanion copyWith({Value<String>? expenseId, Value<int>? createdAt, Value<int>? rowid}) {
    return PaymentRefusalsCompanion(
      expenseId: expenseId ?? this.expenseId,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (expenseId.present) {
      map['expense_id'] = Variable<String>(expenseId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PaymentRefusalsCompanion(')
          ..write('expenseId: $expenseId, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BankDebitsTable extends BankDebits with TableInfo<$BankDebitsTable, BankDebitRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BankDebitsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _shopKeyMeta = const VerificationMeta('shopKey');
  @override
  late final GeneratedColumn<String> shopKey = GeneratedColumn<String>(
    'shop_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountPaiseMeta = const VerificationMeta('amountPaise');
  @override
  late final GeneratedColumn<int> amountPaise = GeneratedColumn<int>(
    'amount_paise',
    aliasedName,
    false,
    check: () => ComparableExpr(amountPaise).isBiggerThanValue(0),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dueDateMeta = const VerificationMeta('dueDate');
  @override
  late final GeneratedColumn<String> dueDate = GeneratedColumn<String>(
    'due_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cardCodeMeta = const VerificationMeta('cardCode');
  @override
  late final GeneratedColumn<String> cardCode = GeneratedColumn<String>(
    'card_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _cardLast4Meta = const VerificationMeta('cardLast4');
  @override
  late final GeneratedColumn<String> cardLast4 = GeneratedColumn<String>(
    'card_last4',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _referenceMeta = const VerificationMeta('reference');
  @override
  late final GeneratedColumn<String> reference = GeneratedColumn<String>(
    'reference',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  @override
  late final GeneratedColumn<String> taskId = GeneratedColumn<String>(
    'task_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _toldAtMeta = const VerificationMeta('toldAt');
  @override
  late final GeneratedColumn<int> toldAt = GeneratedColumn<int>(
    'told_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    shopKey,
    amountPaise,
    dueDate,
    cardCode,
    cardLast4,
    reference,
    taskId,
    toldAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bank_debits';
  @override
  VerificationContext validateIntegrity(Insertable<BankDebitRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('shop_key')) {
      context.handle(_shopKeyMeta, shopKey.isAcceptableOrUnknown(data['shop_key']!, _shopKeyMeta));
    } else if (isInserting) {
      context.missing(_shopKeyMeta);
    }
    if (data.containsKey('amount_paise')) {
      context.handle(_amountPaiseMeta, amountPaise.isAcceptableOrUnknown(data['amount_paise']!, _amountPaiseMeta));
    } else if (isInserting) {
      context.missing(_amountPaiseMeta);
    }
    if (data.containsKey('due_date')) {
      context.handle(_dueDateMeta, dueDate.isAcceptableOrUnknown(data['due_date']!, _dueDateMeta));
    } else if (isInserting) {
      context.missing(_dueDateMeta);
    }
    if (data.containsKey('card_code')) {
      context.handle(_cardCodeMeta, cardCode.isAcceptableOrUnknown(data['card_code']!, _cardCodeMeta));
    }
    if (data.containsKey('card_last4')) {
      context.handle(_cardLast4Meta, cardLast4.isAcceptableOrUnknown(data['card_last4']!, _cardLast4Meta));
    }
    if (data.containsKey('reference')) {
      context.handle(_referenceMeta, reference.isAcceptableOrUnknown(data['reference']!, _referenceMeta));
    }
    if (data.containsKey('task_id')) {
      context.handle(_taskIdMeta, taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta));
    }
    if (data.containsKey('told_at')) {
      context.handle(_toldAtMeta, toldAt.isAcceptableOrUnknown(data['told_at']!, _toldAtMeta));
    } else if (isInserting) {
      context.missing(_toldAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BankDebitRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BankDebitRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      shopKey: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}shop_key'])!,
      amountPaise: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}amount_paise'])!,
      dueDate: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}due_date'])!,
      cardCode: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}card_code']),
      cardLast4: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}card_last4']),
      reference: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}reference']),
      taskId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}task_id']),
      toldAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}told_at'])!,
    );
  }

  @override
  $BankDebitsTable createAlias(String alias) {
    return $BankDebitsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class BankDebitRow extends DataClass implements Insertable<BankDebitRow> {
  final String id;

  /// The shop as the bank writes it, and with capitals and spaces ignored.
  final String name;
  final String shopKey;
  final int amountPaise;

  /// The day it is due by, yyyy-mm-dd.
  final String dueDate;

  /// The credit card it will be taken from: its bank's SMS code, and its
  /// last four digits, null for one told before they were kept.
  final String? cardCode;
  final String? cardLast4;

  /// The bank's reference for the standing instruction, the same each time.
  final String? reference;

  /// The payment the owner saved it as. Not a foreign key: if that is
  /// deleted, the bank's row shows again.
  final String? taskId;

  /// When the bank first told of it, UTC milliseconds.
  final int toldAt;
  const BankDebitRow({
    required this.id,
    required this.name,
    required this.shopKey,
    required this.amountPaise,
    required this.dueDate,
    this.cardCode,
    this.cardLast4,
    this.reference,
    this.taskId,
    required this.toldAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['shop_key'] = Variable<String>(shopKey);
    map['amount_paise'] = Variable<int>(amountPaise);
    map['due_date'] = Variable<String>(dueDate);
    if (!nullToAbsent || cardCode != null) {
      map['card_code'] = Variable<String>(cardCode);
    }
    if (!nullToAbsent || cardLast4 != null) {
      map['card_last4'] = Variable<String>(cardLast4);
    }
    if (!nullToAbsent || reference != null) {
      map['reference'] = Variable<String>(reference);
    }
    if (!nullToAbsent || taskId != null) {
      map['task_id'] = Variable<String>(taskId);
    }
    map['told_at'] = Variable<int>(toldAt);
    return map;
  }

  BankDebitsCompanion toCompanion(bool nullToAbsent) {
    return BankDebitsCompanion(
      id: Value(id),
      name: Value(name),
      shopKey: Value(shopKey),
      amountPaise: Value(amountPaise),
      dueDate: Value(dueDate),
      cardCode: cardCode == null && nullToAbsent ? const Value.absent() : Value(cardCode),
      cardLast4: cardLast4 == null && nullToAbsent ? const Value.absent() : Value(cardLast4),
      reference: reference == null && nullToAbsent ? const Value.absent() : Value(reference),
      taskId: taskId == null && nullToAbsent ? const Value.absent() : Value(taskId),
      toldAt: Value(toldAt),
    );
  }

  factory BankDebitRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BankDebitRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      shopKey: serializer.fromJson<String>(json['shopKey']),
      amountPaise: serializer.fromJson<int>(json['amountPaise']),
      dueDate: serializer.fromJson<String>(json['dueDate']),
      cardCode: serializer.fromJson<String?>(json['cardCode']),
      cardLast4: serializer.fromJson<String?>(json['cardLast4']),
      reference: serializer.fromJson<String?>(json['reference']),
      taskId: serializer.fromJson<String?>(json['taskId']),
      toldAt: serializer.fromJson<int>(json['toldAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'shopKey': serializer.toJson<String>(shopKey),
      'amountPaise': serializer.toJson<int>(amountPaise),
      'dueDate': serializer.toJson<String>(dueDate),
      'cardCode': serializer.toJson<String?>(cardCode),
      'cardLast4': serializer.toJson<String?>(cardLast4),
      'reference': serializer.toJson<String?>(reference),
      'taskId': serializer.toJson<String?>(taskId),
      'toldAt': serializer.toJson<int>(toldAt),
    };
  }

  BankDebitRow copyWith({
    String? id,
    String? name,
    String? shopKey,
    int? amountPaise,
    String? dueDate,
    Value<String?> cardCode = const Value.absent(),
    Value<String?> cardLast4 = const Value.absent(),
    Value<String?> reference = const Value.absent(),
    Value<String?> taskId = const Value.absent(),
    int? toldAt,
  }) => BankDebitRow(
    id: id ?? this.id,
    name: name ?? this.name,
    shopKey: shopKey ?? this.shopKey,
    amountPaise: amountPaise ?? this.amountPaise,
    dueDate: dueDate ?? this.dueDate,
    cardCode: cardCode.present ? cardCode.value : this.cardCode,
    cardLast4: cardLast4.present ? cardLast4.value : this.cardLast4,
    reference: reference.present ? reference.value : this.reference,
    taskId: taskId.present ? taskId.value : this.taskId,
    toldAt: toldAt ?? this.toldAt,
  );
  BankDebitRow copyWithCompanion(BankDebitsCompanion data) {
    return BankDebitRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      shopKey: data.shopKey.present ? data.shopKey.value : this.shopKey,
      amountPaise: data.amountPaise.present ? data.amountPaise.value : this.amountPaise,
      dueDate: data.dueDate.present ? data.dueDate.value : this.dueDate,
      cardCode: data.cardCode.present ? data.cardCode.value : this.cardCode,
      cardLast4: data.cardLast4.present ? data.cardLast4.value : this.cardLast4,
      reference: data.reference.present ? data.reference.value : this.reference,
      taskId: data.taskId.present ? data.taskId.value : this.taskId,
      toldAt: data.toldAt.present ? data.toldAt.value : this.toldAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BankDebitRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('shopKey: $shopKey, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('dueDate: $dueDate, ')
          ..write('cardCode: $cardCode, ')
          ..write('cardLast4: $cardLast4, ')
          ..write('reference: $reference, ')
          ..write('taskId: $taskId, ')
          ..write('toldAt: $toldAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, shopKey, amountPaise, dueDate, cardCode, cardLast4, reference, taskId, toldAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BankDebitRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.shopKey == this.shopKey &&
          other.amountPaise == this.amountPaise &&
          other.dueDate == this.dueDate &&
          other.cardCode == this.cardCode &&
          other.cardLast4 == this.cardLast4 &&
          other.reference == this.reference &&
          other.taskId == this.taskId &&
          other.toldAt == this.toldAt);
}

class BankDebitsCompanion extends UpdateCompanion<BankDebitRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> shopKey;
  final Value<int> amountPaise;
  final Value<String> dueDate;
  final Value<String?> cardCode;
  final Value<String?> cardLast4;
  final Value<String?> reference;
  final Value<String?> taskId;
  final Value<int> toldAt;
  final Value<int> rowid;
  const BankDebitsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.shopKey = const Value.absent(),
    this.amountPaise = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.cardCode = const Value.absent(),
    this.cardLast4 = const Value.absent(),
    this.reference = const Value.absent(),
    this.taskId = const Value.absent(),
    this.toldAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BankDebitsCompanion.insert({
    required String id,
    required String name,
    required String shopKey,
    required int amountPaise,
    required String dueDate,
    this.cardCode = const Value.absent(),
    this.cardLast4 = const Value.absent(),
    this.reference = const Value.absent(),
    this.taskId = const Value.absent(),
    required int toldAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       shopKey = Value(shopKey),
       amountPaise = Value(amountPaise),
       dueDate = Value(dueDate),
       toldAt = Value(toldAt);
  static Insertable<BankDebitRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? shopKey,
    Expression<int>? amountPaise,
    Expression<String>? dueDate,
    Expression<String>? cardCode,
    Expression<String>? cardLast4,
    Expression<String>? reference,
    Expression<String>? taskId,
    Expression<int>? toldAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (shopKey != null) 'shop_key': shopKey,
      if (amountPaise != null) 'amount_paise': amountPaise,
      if (dueDate != null) 'due_date': dueDate,
      if (cardCode != null) 'card_code': cardCode,
      if (cardLast4 != null) 'card_last4': cardLast4,
      if (reference != null) 'reference': reference,
      if (taskId != null) 'task_id': taskId,
      if (toldAt != null) 'told_at': toldAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BankDebitsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? shopKey,
    Value<int>? amountPaise,
    Value<String>? dueDate,
    Value<String?>? cardCode,
    Value<String?>? cardLast4,
    Value<String?>? reference,
    Value<String?>? taskId,
    Value<int>? toldAt,
    Value<int>? rowid,
  }) {
    return BankDebitsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      shopKey: shopKey ?? this.shopKey,
      amountPaise: amountPaise ?? this.amountPaise,
      dueDate: dueDate ?? this.dueDate,
      cardCode: cardCode ?? this.cardCode,
      cardLast4: cardLast4 ?? this.cardLast4,
      reference: reference ?? this.reference,
      taskId: taskId ?? this.taskId,
      toldAt: toldAt ?? this.toldAt,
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
    if (shopKey.present) {
      map['shop_key'] = Variable<String>(shopKey.value);
    }
    if (amountPaise.present) {
      map['amount_paise'] = Variable<int>(amountPaise.value);
    }
    if (dueDate.present) {
      map['due_date'] = Variable<String>(dueDate.value);
    }
    if (cardCode.present) {
      map['card_code'] = Variable<String>(cardCode.value);
    }
    if (cardLast4.present) {
      map['card_last4'] = Variable<String>(cardLast4.value);
    }
    if (reference.present) {
      map['reference'] = Variable<String>(reference.value);
    }
    if (taskId.present) {
      map['task_id'] = Variable<String>(taskId.value);
    }
    if (toldAt.present) {
      map['told_at'] = Variable<int>(toldAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BankDebitsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('shopKey: $shopKey, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('dueDate: $dueDate, ')
          ..write('cardCode: $cardCode, ')
          ..write('cardLast4: $cardLast4, ')
          ..write('reference: $reference, ')
          ..write('taskId: $taskId, ')
          ..write('toldAt: $toldAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RepeatAnswersTable extends RepeatAnswers with TableInfo<$RepeatAnswersTable, RepeatAnswerRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RepeatAnswersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _shopKeyMeta = const VerificationMeta('shopKey');
  @override
  late final GeneratedColumn<String> shopKey = GeneratedColumn<String>(
    'shop_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _answeredAtMeta = const VerificationMeta('answeredAt');
  @override
  late final GeneratedColumn<int> answeredAt = GeneratedColumn<int>(
    'answered_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _neverMeta = const VerificationMeta('never');
  @override
  late final GeneratedColumn<bool> never = GeneratedColumn<bool>(
    'never',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("never" IN (0, 1))'),
  );
  @override
  List<GeneratedColumn> get $columns => [shopKey, answeredAt, never];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'repeat_answers';
  @override
  VerificationContext validateIntegrity(Insertable<RepeatAnswerRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('shop_key')) {
      context.handle(_shopKeyMeta, shopKey.isAcceptableOrUnknown(data['shop_key']!, _shopKeyMeta));
    } else if (isInserting) {
      context.missing(_shopKeyMeta);
    }
    if (data.containsKey('answered_at')) {
      context.handle(_answeredAtMeta, answeredAt.isAcceptableOrUnknown(data['answered_at']!, _answeredAtMeta));
    }
    if (data.containsKey('never')) {
      context.handle(_neverMeta, never.isAcceptableOrUnknown(data['never']!, _neverMeta));
    } else if (isInserting) {
      context.missing(_neverMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {shopKey};
  @override
  RepeatAnswerRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RepeatAnswerRow(
      shopKey: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}shop_key'])!,
      answeredAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}answered_at']),
      never: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}never'])!,
    );
  }

  @override
  $RepeatAnswersTable createAlias(String alias) {
    return $RepeatAnswersTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class RepeatAnswerRow extends DataClass implements Insertable<RepeatAnswerRow> {
  final String shopKey;

  /// When "Yes" or "No" was tapped, UTC milliseconds, for the three a day;
  /// null for a payment stopped or deleted without being asked.
  final int? answeredAt;

  /// "No", or its payment was stopped or deleted.
  final bool never;
  const RepeatAnswerRow({required this.shopKey, this.answeredAt, required this.never});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['shop_key'] = Variable<String>(shopKey);
    if (!nullToAbsent || answeredAt != null) {
      map['answered_at'] = Variable<int>(answeredAt);
    }
    map['never'] = Variable<bool>(never);
    return map;
  }

  RepeatAnswersCompanion toCompanion(bool nullToAbsent) {
    return RepeatAnswersCompanion(
      shopKey: Value(shopKey),
      answeredAt: answeredAt == null && nullToAbsent ? const Value.absent() : Value(answeredAt),
      never: Value(never),
    );
  }

  factory RepeatAnswerRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RepeatAnswerRow(
      shopKey: serializer.fromJson<String>(json['shopKey']),
      answeredAt: serializer.fromJson<int?>(json['answeredAt']),
      never: serializer.fromJson<bool>(json['never']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'shopKey': serializer.toJson<String>(shopKey),
      'answeredAt': serializer.toJson<int?>(answeredAt),
      'never': serializer.toJson<bool>(never),
    };
  }

  RepeatAnswerRow copyWith({String? shopKey, Value<int?> answeredAt = const Value.absent(), bool? never}) =>
      RepeatAnswerRow(
        shopKey: shopKey ?? this.shopKey,
        answeredAt: answeredAt.present ? answeredAt.value : this.answeredAt,
        never: never ?? this.never,
      );
  RepeatAnswerRow copyWithCompanion(RepeatAnswersCompanion data) {
    return RepeatAnswerRow(
      shopKey: data.shopKey.present ? data.shopKey.value : this.shopKey,
      answeredAt: data.answeredAt.present ? data.answeredAt.value : this.answeredAt,
      never: data.never.present ? data.never.value : this.never,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RepeatAnswerRow(')
          ..write('shopKey: $shopKey, ')
          ..write('answeredAt: $answeredAt, ')
          ..write('never: $never')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(shopKey, answeredAt, never);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RepeatAnswerRow &&
          other.shopKey == this.shopKey &&
          other.answeredAt == this.answeredAt &&
          other.never == this.never);
}

class RepeatAnswersCompanion extends UpdateCompanion<RepeatAnswerRow> {
  final Value<String> shopKey;
  final Value<int?> answeredAt;
  final Value<bool> never;
  final Value<int> rowid;
  const RepeatAnswersCompanion({
    this.shopKey = const Value.absent(),
    this.answeredAt = const Value.absent(),
    this.never = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RepeatAnswersCompanion.insert({
    required String shopKey,
    this.answeredAt = const Value.absent(),
    required bool never,
    this.rowid = const Value.absent(),
  }) : shopKey = Value(shopKey),
       never = Value(never);
  static Insertable<RepeatAnswerRow> custom({
    Expression<String>? shopKey,
    Expression<int>? answeredAt,
    Expression<bool>? never,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (shopKey != null) 'shop_key': shopKey,
      if (answeredAt != null) 'answered_at': answeredAt,
      if (never != null) 'never': never,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RepeatAnswersCompanion copyWith({
    Value<String>? shopKey,
    Value<int?>? answeredAt,
    Value<bool>? never,
    Value<int>? rowid,
  }) {
    return RepeatAnswersCompanion(
      shopKey: shopKey ?? this.shopKey,
      answeredAt: answeredAt ?? this.answeredAt,
      never: never ?? this.never,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (shopKey.present) {
      map['shop_key'] = Variable<String>(shopKey.value);
    }
    if (answeredAt.present) {
      map['answered_at'] = Variable<int>(answeredAt.value);
    }
    if (never.present) {
      map['never'] = Variable<bool>(never.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RepeatAnswersCompanion(')
          ..write('shopKey: $shopKey, ')
          ..write('answeredAt: $answeredAt, ')
          ..write('never: $never, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $VaultCategoriesTable extends VaultCategories with TableInfo<$VaultCategoriesTable, VaultCategoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VaultCategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colourMeta = const VerificationMeta('colour');
  @override
  late final GeneratedColumn<int> colour = GeneratedColumn<int>(
    'colour',
    aliasedName,
    false,
    check: () => ComparableExpr(colour).isBetweenValues(0, 7),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _builtInMeta = const VerificationMeta('builtIn');
  @override
  late final GeneratedColumn<bool> builtIn = GeneratedColumn<bool>(
    'built_in',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("built_in" IN (0, 1))'),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta('position');
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, colour, icon, builtIn, position, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'vault_categories';
  @override
  VerificationContext validateIntegrity(Insertable<VaultCategoryRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('colour')) {
      context.handle(_colourMeta, colour.isAcceptableOrUnknown(data['colour']!, _colourMeta));
    } else if (isInserting) {
      context.missing(_colourMeta);
    }
    if (data.containsKey('icon')) {
      context.handle(_iconMeta, icon.isAcceptableOrUnknown(data['icon']!, _iconMeta));
    } else if (isInserting) {
      context.missing(_iconMeta);
    }
    if (data.containsKey('built_in')) {
      context.handle(_builtInMeta, builtIn.isAcceptableOrUnknown(data['built_in']!, _builtInMeta));
    } else if (isInserting) {
      context.missing(_builtInMeta);
    }
    if (data.containsKey('position')) {
      context.handle(_positionMeta, position.isAcceptableOrUnknown(data['position']!, _positionMeta));
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  VaultCategoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VaultCategoryRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      colour: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}colour'])!,
      icon: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}icon'])!,
      builtIn: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}built_in'])!,
      position: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}position'])!,
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $VaultCategoriesTable createAlias(String alias) {
    return $VaultCategoriesTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class VaultCategoryRow extends DataClass implements Insertable<VaultCategoryRow> {
  final String id;
  final String name;

  /// An index into the Vault's eight deep colours.
  final int colour;

  /// A glyph key, such as `id` or `shield`.
  final String icon;

  /// A default keeps its name and can't be deleted (owner, 11 Dec 2026).
  final bool builtIn;

  /// Where it shows on the Vault page: the defaults first, then the owner's
  /// own in the order they were added.
  final int position;

  /// UTC milliseconds.
  final int createdAt;
  const VaultCategoryRow({
    required this.id,
    required this.name,
    required this.colour,
    required this.icon,
    required this.builtIn,
    required this.position,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['colour'] = Variable<int>(colour);
    map['icon'] = Variable<String>(icon);
    map['built_in'] = Variable<bool>(builtIn);
    map['position'] = Variable<int>(position);
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  VaultCategoriesCompanion toCompanion(bool nullToAbsent) {
    return VaultCategoriesCompanion(
      id: Value(id),
      name: Value(name),
      colour: Value(colour),
      icon: Value(icon),
      builtIn: Value(builtIn),
      position: Value(position),
      createdAt: Value(createdAt),
    );
  }

  factory VaultCategoryRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VaultCategoryRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      colour: serializer.fromJson<int>(json['colour']),
      icon: serializer.fromJson<String>(json['icon']),
      builtIn: serializer.fromJson<bool>(json['builtIn']),
      position: serializer.fromJson<int>(json['position']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'colour': serializer.toJson<int>(colour),
      'icon': serializer.toJson<String>(icon),
      'builtIn': serializer.toJson<bool>(builtIn),
      'position': serializer.toJson<int>(position),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  VaultCategoryRow copyWith({
    String? id,
    String? name,
    int? colour,
    String? icon,
    bool? builtIn,
    int? position,
    int? createdAt,
  }) => VaultCategoryRow(
    id: id ?? this.id,
    name: name ?? this.name,
    colour: colour ?? this.colour,
    icon: icon ?? this.icon,
    builtIn: builtIn ?? this.builtIn,
    position: position ?? this.position,
    createdAt: createdAt ?? this.createdAt,
  );
  VaultCategoryRow copyWithCompanion(VaultCategoriesCompanion data) {
    return VaultCategoryRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      colour: data.colour.present ? data.colour.value : this.colour,
      icon: data.icon.present ? data.icon.value : this.icon,
      builtIn: data.builtIn.present ? data.builtIn.value : this.builtIn,
      position: data.position.present ? data.position.value : this.position,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('VaultCategoryRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('colour: $colour, ')
          ..write('icon: $icon, ')
          ..write('builtIn: $builtIn, ')
          ..write('position: $position, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, colour, icon, builtIn, position, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VaultCategoryRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.colour == this.colour &&
          other.icon == this.icon &&
          other.builtIn == this.builtIn &&
          other.position == this.position &&
          other.createdAt == this.createdAt);
}

class VaultCategoriesCompanion extends UpdateCompanion<VaultCategoryRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<int> colour;
  final Value<String> icon;
  final Value<bool> builtIn;
  final Value<int> position;
  final Value<int> createdAt;
  final Value<int> rowid;
  const VaultCategoriesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.colour = const Value.absent(),
    this.icon = const Value.absent(),
    this.builtIn = const Value.absent(),
    this.position = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  VaultCategoriesCompanion.insert({
    required String id,
    required String name,
    required int colour,
    required String icon,
    required bool builtIn,
    required int position,
    required int createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       colour = Value(colour),
       icon = Value(icon),
       builtIn = Value(builtIn),
       position = Value(position),
       createdAt = Value(createdAt);
  static Insertable<VaultCategoryRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<int>? colour,
    Expression<String>? icon,
    Expression<bool>? builtIn,
    Expression<int>? position,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (colour != null) 'colour': colour,
      if (icon != null) 'icon': icon,
      if (builtIn != null) 'built_in': builtIn,
      if (position != null) 'position': position,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  VaultCategoriesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<int>? colour,
    Value<String>? icon,
    Value<bool>? builtIn,
    Value<int>? position,
    Value<int>? createdAt,
    Value<int>? rowid,
  }) {
    return VaultCategoriesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      colour: colour ?? this.colour,
      icon: icon ?? this.icon,
      builtIn: builtIn ?? this.builtIn,
      position: position ?? this.position,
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
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (colour.present) {
      map['colour'] = Variable<int>(colour.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (builtIn.present) {
      map['built_in'] = Variable<bool>(builtIn.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VaultCategoriesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('colour: $colour, ')
          ..write('icon: $icon, ')
          ..write('builtIn: $builtIn, ')
          ..write('position: $position, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $VaultDocumentsTable extends VaultDocuments with TableInfo<$VaultDocumentsTable, VaultDocumentRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VaultDocumentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta('categoryId');
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES vault_categories (id)'),
  );
  static const VerificationMeta _fileIdMeta = const VerificationMeta('fileId');
  @override
  late final GeneratedColumn<String> fileId = GeneratedColumn<String>(
    'file_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    check: () => kind.isIn(const ['pdf', 'image']),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pagesMeta = const VerificationMeta('pages');
  @override
  late final GeneratedColumn<int> pages = GeneratedColumn<int>(
    'pages',
    aliasedName,
    false,
    check: () => ComparableExpr(pages).isBiggerOrEqualValue(1),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bytesMeta = const VerificationMeta('bytes');
  @override
  late final GeneratedColumn<int> bytes = GeneratedColumn<int>(
    'bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expiresOnMeta = const VerificationMeta('expiresOn');
  @override
  late final GeneratedColumn<String> expiresOn = GeneratedColumn<String>(
    'expires_on',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    categoryId,
    fileId,
    kind,
    pages,
    bytes,
    expiresOn,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'vault_documents';
  @override
  VerificationContext validateIntegrity(Insertable<VaultDocumentRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(_categoryIdMeta, categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta));
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    if (data.containsKey('file_id')) {
      context.handle(_fileIdMeta, fileId.isAcceptableOrUnknown(data['file_id']!, _fileIdMeta));
    } else if (isInserting) {
      context.missing(_fileIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(_kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('pages')) {
      context.handle(_pagesMeta, pages.isAcceptableOrUnknown(data['pages']!, _pagesMeta));
    } else if (isInserting) {
      context.missing(_pagesMeta);
    }
    if (data.containsKey('bytes')) {
      context.handle(_bytesMeta, bytes.isAcceptableOrUnknown(data['bytes']!, _bytesMeta));
    } else if (isInserting) {
      context.missing(_bytesMeta);
    }
    if (data.containsKey('expires_on')) {
      context.handle(_expiresOnMeta, expiresOn.isAcceptableOrUnknown(data['expires_on']!, _expiresOnMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta, updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  VaultDocumentRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VaultDocumentRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      categoryId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}category_id'])!,
      fileId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}file_id'])!,
      kind: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      pages: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}pages'])!,
      bytes: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}bytes'])!,
      expiresOn: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}expires_on']),
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $VaultDocumentsTable createAlias(String alias) {
    return $VaultDocumentsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class VaultDocumentRow extends DataClass implements Insertable<VaultDocumentRow> {
  final String id;
  final String name;

  /// A category can't be deleted while it holds documents.
  final String categoryId;

  /// The encrypted file's id in the file store (ADR 0010).
  final String fileId;

  /// pdf or image.
  final String kind;

  /// A PDF's pages; 1 for a photo.
  final int pages;

  /// The original file's size.
  final int bytes;

  /// The day it expires, yyyy-mm-dd; null when it doesn't.
  final String? expiresOn;

  /// UTC milliseconds.
  final int createdAt;
  final int updatedAt;
  const VaultDocumentRow({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.fileId,
    required this.kind,
    required this.pages,
    required this.bytes,
    this.expiresOn,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['category_id'] = Variable<String>(categoryId);
    map['file_id'] = Variable<String>(fileId);
    map['kind'] = Variable<String>(kind);
    map['pages'] = Variable<int>(pages);
    map['bytes'] = Variable<int>(bytes);
    if (!nullToAbsent || expiresOn != null) {
      map['expires_on'] = Variable<String>(expiresOn);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  VaultDocumentsCompanion toCompanion(bool nullToAbsent) {
    return VaultDocumentsCompanion(
      id: Value(id),
      name: Value(name),
      categoryId: Value(categoryId),
      fileId: Value(fileId),
      kind: Value(kind),
      pages: Value(pages),
      bytes: Value(bytes),
      expiresOn: expiresOn == null && nullToAbsent ? const Value.absent() : Value(expiresOn),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory VaultDocumentRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VaultDocumentRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      categoryId: serializer.fromJson<String>(json['categoryId']),
      fileId: serializer.fromJson<String>(json['fileId']),
      kind: serializer.fromJson<String>(json['kind']),
      pages: serializer.fromJson<int>(json['pages']),
      bytes: serializer.fromJson<int>(json['bytes']),
      expiresOn: serializer.fromJson<String?>(json['expiresOn']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'categoryId': serializer.toJson<String>(categoryId),
      'fileId': serializer.toJson<String>(fileId),
      'kind': serializer.toJson<String>(kind),
      'pages': serializer.toJson<int>(pages),
      'bytes': serializer.toJson<int>(bytes),
      'expiresOn': serializer.toJson<String?>(expiresOn),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  VaultDocumentRow copyWith({
    String? id,
    String? name,
    String? categoryId,
    String? fileId,
    String? kind,
    int? pages,
    int? bytes,
    Value<String?> expiresOn = const Value.absent(),
    int? createdAt,
    int? updatedAt,
  }) => VaultDocumentRow(
    id: id ?? this.id,
    name: name ?? this.name,
    categoryId: categoryId ?? this.categoryId,
    fileId: fileId ?? this.fileId,
    kind: kind ?? this.kind,
    pages: pages ?? this.pages,
    bytes: bytes ?? this.bytes,
    expiresOn: expiresOn.present ? expiresOn.value : this.expiresOn,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  VaultDocumentRow copyWithCompanion(VaultDocumentsCompanion data) {
    return VaultDocumentRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      categoryId: data.categoryId.present ? data.categoryId.value : this.categoryId,
      fileId: data.fileId.present ? data.fileId.value : this.fileId,
      kind: data.kind.present ? data.kind.value : this.kind,
      pages: data.pages.present ? data.pages.value : this.pages,
      bytes: data.bytes.present ? data.bytes.value : this.bytes,
      expiresOn: data.expiresOn.present ? data.expiresOn.value : this.expiresOn,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('VaultDocumentRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('categoryId: $categoryId, ')
          ..write('fileId: $fileId, ')
          ..write('kind: $kind, ')
          ..write('pages: $pages, ')
          ..write('bytes: $bytes, ')
          ..write('expiresOn: $expiresOn, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, categoryId, fileId, kind, pages, bytes, expiresOn, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VaultDocumentRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.categoryId == this.categoryId &&
          other.fileId == this.fileId &&
          other.kind == this.kind &&
          other.pages == this.pages &&
          other.bytes == this.bytes &&
          other.expiresOn == this.expiresOn &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class VaultDocumentsCompanion extends UpdateCompanion<VaultDocumentRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> categoryId;
  final Value<String> fileId;
  final Value<String> kind;
  final Value<int> pages;
  final Value<int> bytes;
  final Value<String?> expiresOn;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const VaultDocumentsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.fileId = const Value.absent(),
    this.kind = const Value.absent(),
    this.pages = const Value.absent(),
    this.bytes = const Value.absent(),
    this.expiresOn = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  VaultDocumentsCompanion.insert({
    required String id,
    required String name,
    required String categoryId,
    required String fileId,
    required String kind,
    required int pages,
    required int bytes,
    this.expiresOn = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       categoryId = Value(categoryId),
       fileId = Value(fileId),
       kind = Value(kind),
       pages = Value(pages),
       bytes = Value(bytes),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<VaultDocumentRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? categoryId,
    Expression<String>? fileId,
    Expression<String>? kind,
    Expression<int>? pages,
    Expression<int>? bytes,
    Expression<String>? expiresOn,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (categoryId != null) 'category_id': categoryId,
      if (fileId != null) 'file_id': fileId,
      if (kind != null) 'kind': kind,
      if (pages != null) 'pages': pages,
      if (bytes != null) 'bytes': bytes,
      if (expiresOn != null) 'expires_on': expiresOn,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  VaultDocumentsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? categoryId,
    Value<String>? fileId,
    Value<String>? kind,
    Value<int>? pages,
    Value<int>? bytes,
    Value<String?>? expiresOn,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return VaultDocumentsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      categoryId: categoryId ?? this.categoryId,
      fileId: fileId ?? this.fileId,
      kind: kind ?? this.kind,
      pages: pages ?? this.pages,
      bytes: bytes ?? this.bytes,
      expiresOn: expiresOn ?? this.expiresOn,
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
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (fileId.present) {
      map['file_id'] = Variable<String>(fileId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (pages.present) {
      map['pages'] = Variable<int>(pages.value);
    }
    if (bytes.present) {
      map['bytes'] = Variable<int>(bytes.value);
    }
    if (expiresOn.present) {
      map['expires_on'] = Variable<String>(expiresOn.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VaultDocumentsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('categoryId: $categoryId, ')
          ..write('fileId: $fileId, ')
          ..write('kind: $kind, ')
          ..write('pages: $pages, ')
          ..write('bytes: $bytes, ')
          ..write('expiresOn: $expiresOn, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $UsageDaysTable extends UsageDays with TableInfo<$UsageDaysTable, UsageDayRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UsageDaysTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<String> day = GeneratedColumn<String>(
    'day',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hoursMeta = const VerificationMeta('hours');
  @override
  late final GeneratedColumn<String> hours = GeneratedColumn<String>(
    'hours',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _unlocksMeta = const VerificationMeta('unlocks');
  @override
  late final GeneratedColumn<int> unlocks = GeneratedColumn<int>(
    'unlocks',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _savedAtMeta = const VerificationMeta('savedAt');
  @override
  late final GeneratedColumn<int> savedAt = GeneratedColumn<int>(
    'saved_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [day, hours, unlocks, savedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'usage_days';
  @override
  VerificationContext validateIntegrity(Insertable<UsageDayRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('day')) {
      context.handle(_dayMeta, day.isAcceptableOrUnknown(data['day']!, _dayMeta));
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    if (data.containsKey('hours')) {
      context.handle(_hoursMeta, hours.isAcceptableOrUnknown(data['hours']!, _hoursMeta));
    } else if (isInserting) {
      context.missing(_hoursMeta);
    }
    if (data.containsKey('unlocks')) {
      context.handle(_unlocksMeta, unlocks.isAcceptableOrUnknown(data['unlocks']!, _unlocksMeta));
    } else if (isInserting) {
      context.missing(_unlocksMeta);
    }
    if (data.containsKey('saved_at')) {
      context.handle(_savedAtMeta, savedAt.isAcceptableOrUnknown(data['saved_at']!, _savedAtMeta));
    } else if (isInserting) {
      context.missing(_savedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {day};
  @override
  UsageDayRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UsageDayRow(
      day: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}day'])!,
      hours: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}hours'])!,
      unlocks: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}unlocks'])!,
      savedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}saved_at'])!,
    );
  }

  @override
  $UsageDaysTable createAlias(String alias) {
    return $UsageDaysTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class UsageDayRow extends DataClass implements Insertable<UsageDayRow> {
  /// The day, yyyy-mm-dd.
  final String day;

  /// Milliseconds on screen in each of the 24 hours, comma-separated.
  final String hours;

  /// How many times the phone was unlocked.
  final int unlocks;

  /// UTC milliseconds.
  final int savedAt;
  const UsageDayRow({required this.day, required this.hours, required this.unlocks, required this.savedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['day'] = Variable<String>(day);
    map['hours'] = Variable<String>(hours);
    map['unlocks'] = Variable<int>(unlocks);
    map['saved_at'] = Variable<int>(savedAt);
    return map;
  }

  UsageDaysCompanion toCompanion(bool nullToAbsent) {
    return UsageDaysCompanion(day: Value(day), hours: Value(hours), unlocks: Value(unlocks), savedAt: Value(savedAt));
  }

  factory UsageDayRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UsageDayRow(
      day: serializer.fromJson<String>(json['day']),
      hours: serializer.fromJson<String>(json['hours']),
      unlocks: serializer.fromJson<int>(json['unlocks']),
      savedAt: serializer.fromJson<int>(json['savedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'day': serializer.toJson<String>(day),
      'hours': serializer.toJson<String>(hours),
      'unlocks': serializer.toJson<int>(unlocks),
      'savedAt': serializer.toJson<int>(savedAt),
    };
  }

  UsageDayRow copyWith({String? day, String? hours, int? unlocks, int? savedAt}) => UsageDayRow(
    day: day ?? this.day,
    hours: hours ?? this.hours,
    unlocks: unlocks ?? this.unlocks,
    savedAt: savedAt ?? this.savedAt,
  );
  UsageDayRow copyWithCompanion(UsageDaysCompanion data) {
    return UsageDayRow(
      day: data.day.present ? data.day.value : this.day,
      hours: data.hours.present ? data.hours.value : this.hours,
      unlocks: data.unlocks.present ? data.unlocks.value : this.unlocks,
      savedAt: data.savedAt.present ? data.savedAt.value : this.savedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UsageDayRow(')
          ..write('day: $day, ')
          ..write('hours: $hours, ')
          ..write('unlocks: $unlocks, ')
          ..write('savedAt: $savedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(day, hours, unlocks, savedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UsageDayRow &&
          other.day == this.day &&
          other.hours == this.hours &&
          other.unlocks == this.unlocks &&
          other.savedAt == this.savedAt);
}

class UsageDaysCompanion extends UpdateCompanion<UsageDayRow> {
  final Value<String> day;
  final Value<String> hours;
  final Value<int> unlocks;
  final Value<int> savedAt;
  final Value<int> rowid;
  const UsageDaysCompanion({
    this.day = const Value.absent(),
    this.hours = const Value.absent(),
    this.unlocks = const Value.absent(),
    this.savedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UsageDaysCompanion.insert({
    required String day,
    required String hours,
    required int unlocks,
    required int savedAt,
    this.rowid = const Value.absent(),
  }) : day = Value(day),
       hours = Value(hours),
       unlocks = Value(unlocks),
       savedAt = Value(savedAt);
  static Insertable<UsageDayRow> custom({
    Expression<String>? day,
    Expression<String>? hours,
    Expression<int>? unlocks,
    Expression<int>? savedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (day != null) 'day': day,
      if (hours != null) 'hours': hours,
      if (unlocks != null) 'unlocks': unlocks,
      if (savedAt != null) 'saved_at': savedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UsageDaysCompanion copyWith({
    Value<String>? day,
    Value<String>? hours,
    Value<int>? unlocks,
    Value<int>? savedAt,
    Value<int>? rowid,
  }) {
    return UsageDaysCompanion(
      day: day ?? this.day,
      hours: hours ?? this.hours,
      unlocks: unlocks ?? this.unlocks,
      savedAt: savedAt ?? this.savedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (day.present) {
      map['day'] = Variable<String>(day.value);
    }
    if (hours.present) {
      map['hours'] = Variable<String>(hours.value);
    }
    if (unlocks.present) {
      map['unlocks'] = Variable<int>(unlocks.value);
    }
    if (savedAt.present) {
      map['saved_at'] = Variable<int>(savedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UsageDaysCompanion(')
          ..write('day: $day, ')
          ..write('hours: $hours, ')
          ..write('unlocks: $unlocks, ')
          ..write('savedAt: $savedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $UsageAppDaysTable extends UsageAppDays with TableInfo<$UsageAppDaysTable, UsageAppDayRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UsageAppDaysTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<String> day = GeneratedColumn<String>(
    'day',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES usage_days (day) ON DELETE CASCADE'),
  );
  static const VerificationMeta _packageNameMeta = const VerificationMeta('packageName');
  @override
  late final GeneratedColumn<String> packageName = GeneratedColumn<String>(
    'package_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _millisMeta = const VerificationMeta('millis');
  @override
  late final GeneratedColumn<int> millis = GeneratedColumn<int>(
    'millis',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _opensMeta = const VerificationMeta('opens');
  @override
  late final GeneratedColumn<int> opens = GeneratedColumn<int>(
    'opens',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [day, packageName, millis, opens];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'usage_app_days';
  @override
  VerificationContext validateIntegrity(Insertable<UsageAppDayRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('day')) {
      context.handle(_dayMeta, day.isAcceptableOrUnknown(data['day']!, _dayMeta));
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    if (data.containsKey('package_name')) {
      context.handle(_packageNameMeta, packageName.isAcceptableOrUnknown(data['package_name']!, _packageNameMeta));
    } else if (isInserting) {
      context.missing(_packageNameMeta);
    }
    if (data.containsKey('millis')) {
      context.handle(_millisMeta, millis.isAcceptableOrUnknown(data['millis']!, _millisMeta));
    } else if (isInserting) {
      context.missing(_millisMeta);
    }
    if (data.containsKey('opens')) {
      context.handle(_opensMeta, opens.isAcceptableOrUnknown(data['opens']!, _opensMeta));
    } else if (isInserting) {
      context.missing(_opensMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {day, packageName};
  @override
  UsageAppDayRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UsageAppDayRow(
      day: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}day'])!,
      packageName: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}package_name'])!,
      millis: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}millis'])!,
      opens: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}opens'])!,
    );
  }

  @override
  $UsageAppDaysTable createAlias(String alias) {
    return $UsageAppDaysTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class UsageAppDayRow extends DataClass implements Insertable<UsageAppDayRow> {
  final String day;

  /// The app's package name, such as `com.example.app`.
  final String packageName;

  /// Milliseconds on screen.
  final int millis;

  /// How many times it came to the front.
  final int opens;
  const UsageAppDayRow({required this.day, required this.packageName, required this.millis, required this.opens});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['day'] = Variable<String>(day);
    map['package_name'] = Variable<String>(packageName);
    map['millis'] = Variable<int>(millis);
    map['opens'] = Variable<int>(opens);
    return map;
  }

  UsageAppDaysCompanion toCompanion(bool nullToAbsent) {
    return UsageAppDaysCompanion(
      day: Value(day),
      packageName: Value(packageName),
      millis: Value(millis),
      opens: Value(opens),
    );
  }

  factory UsageAppDayRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UsageAppDayRow(
      day: serializer.fromJson<String>(json['day']),
      packageName: serializer.fromJson<String>(json['packageName']),
      millis: serializer.fromJson<int>(json['millis']),
      opens: serializer.fromJson<int>(json['opens']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'day': serializer.toJson<String>(day),
      'packageName': serializer.toJson<String>(packageName),
      'millis': serializer.toJson<int>(millis),
      'opens': serializer.toJson<int>(opens),
    };
  }

  UsageAppDayRow copyWith({String? day, String? packageName, int? millis, int? opens}) => UsageAppDayRow(
    day: day ?? this.day,
    packageName: packageName ?? this.packageName,
    millis: millis ?? this.millis,
    opens: opens ?? this.opens,
  );
  UsageAppDayRow copyWithCompanion(UsageAppDaysCompanion data) {
    return UsageAppDayRow(
      day: data.day.present ? data.day.value : this.day,
      packageName: data.packageName.present ? data.packageName.value : this.packageName,
      millis: data.millis.present ? data.millis.value : this.millis,
      opens: data.opens.present ? data.opens.value : this.opens,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UsageAppDayRow(')
          ..write('day: $day, ')
          ..write('packageName: $packageName, ')
          ..write('millis: $millis, ')
          ..write('opens: $opens')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(day, packageName, millis, opens);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UsageAppDayRow &&
          other.day == this.day &&
          other.packageName == this.packageName &&
          other.millis == this.millis &&
          other.opens == this.opens);
}

class UsageAppDaysCompanion extends UpdateCompanion<UsageAppDayRow> {
  final Value<String> day;
  final Value<String> packageName;
  final Value<int> millis;
  final Value<int> opens;
  final Value<int> rowid;
  const UsageAppDaysCompanion({
    this.day = const Value.absent(),
    this.packageName = const Value.absent(),
    this.millis = const Value.absent(),
    this.opens = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UsageAppDaysCompanion.insert({
    required String day,
    required String packageName,
    required int millis,
    required int opens,
    this.rowid = const Value.absent(),
  }) : day = Value(day),
       packageName = Value(packageName),
       millis = Value(millis),
       opens = Value(opens);
  static Insertable<UsageAppDayRow> custom({
    Expression<String>? day,
    Expression<String>? packageName,
    Expression<int>? millis,
    Expression<int>? opens,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (day != null) 'day': day,
      if (packageName != null) 'package_name': packageName,
      if (millis != null) 'millis': millis,
      if (opens != null) 'opens': opens,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UsageAppDaysCompanion copyWith({
    Value<String>? day,
    Value<String>? packageName,
    Value<int>? millis,
    Value<int>? opens,
    Value<int>? rowid,
  }) {
    return UsageAppDaysCompanion(
      day: day ?? this.day,
      packageName: packageName ?? this.packageName,
      millis: millis ?? this.millis,
      opens: opens ?? this.opens,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (day.present) {
      map['day'] = Variable<String>(day.value);
    }
    if (packageName.present) {
      map['package_name'] = Variable<String>(packageName.value);
    }
    if (millis.present) {
      map['millis'] = Variable<int>(millis.value);
    }
    if (opens.present) {
      map['opens'] = Variable<int>(opens.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UsageAppDaysCompanion(')
          ..write('day: $day, ')
          ..write('packageName: $packageName, ')
          ..write('millis: $millis, ')
          ..write('opens: $opens, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $JobCheckpointsTable jobCheckpoints = $JobCheckpointsTable(this);
  late final $AppSettingsTable appSettings = $AppSettingsTable(this);
  late final $AccountsTable accounts = $AccountsTable(this);
  late final $OwnUpiIdsTable ownUpiIds = $OwnUpiIdsTable(this);
  late final $CategoriesTable categories = $CategoriesTable(this);
  late final $LedgerTransactionsTable ledgerTransactions = $LedgerTransactionsTable(this);
  late final $PeopleTable people = $PeopleTable(this);
  late final $LoansTable loans = $LoansTable(this);
  late final $PostingsTable postings = $PostingsTable(this);
  late final $TransactionRevisionsTable transactionRevisions = $TransactionRevisionsTable(this);
  late final $BalanceCheckpointsTable balanceCheckpoints = $BalanceCheckpointsTable(this);
  late final $BackupConfigsTable backupConfigs = $BackupConfigsTable(this);
  late final $BackupRunsTable backupRuns = $BackupRunsTable(this);
  late final $CaptureDraftsTable captureDrafts = $CaptureDraftsTable(this);
  late final $TransactionSourcesTable transactionSources = $TransactionSourcesTable(this);
  late final $MerchantMemoryTable merchantMemory = $MerchantMemoryTable(this);
  late final $SplitPairsTable splitPairs = $SplitPairsTable(this);
  late final $IgnoredPatternsTable ignoredPatterns = $IgnoredPatternsTable(this);
  late final $TripsTable trips = $TripsTable(this);
  late final $TicketDraftsTable ticketDrafts = $TicketDraftsTable(this);
  late final $ShowsTable shows = $ShowsTable(this);
  late final $NotesTable notes = $NotesTable(this);
  late final $NoteItemsTable noteItems = $NoteItemsTable(this);
  late final $TasksTable tasks = $TasksTable(this);
  late final $PaymentRefusalsTable paymentRefusals = $PaymentRefusalsTable(this);
  late final $BankDebitsTable bankDebits = $BankDebitsTable(this);
  late final $RepeatAnswersTable repeatAnswers = $RepeatAnswersTable(this);
  late final $VaultCategoriesTable vaultCategories = $VaultCategoriesTable(this);
  late final $VaultDocumentsTable vaultDocuments = $VaultDocumentsTable(this);
  late final $UsageDaysTable usageDays = $UsageDaysTable(this);
  late final $UsageAppDaysTable usageAppDays = $UsageAppDaysTable(this);
  late final Index ledgerTransactionsRefundOf = Index(
    'ledger_transactions_refund_of',
    'CREATE INDEX ledger_transactions_refund_of ON ledger_transactions (refund_of) WHERE refund_of IS NOT NULL',
  );
  late final Index ledgerTransactionsSplitOf = Index(
    'ledger_transactions_split_of',
    'CREATE INDEX ledger_transactions_split_of ON ledger_transactions (split_of) WHERE split_of IS NOT NULL',
  );
  late final Index transactionSourcesOneRole = Index(
    'transaction_sources_one_role',
    'CREATE UNIQUE INDEX transaction_sources_one_role ON transaction_sources (transaction_id, role) WHERE role IN (\'primary\', \'pair_debit\', \'pair_credit\')',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables => allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    jobCheckpoints,
    appSettings,
    accounts,
    ownUpiIds,
    categories,
    ledgerTransactions,
    people,
    loans,
    postings,
    transactionRevisions,
    balanceCheckpoints,
    backupConfigs,
    backupRuns,
    captureDrafts,
    transactionSources,
    merchantMemory,
    splitPairs,
    ignoredPatterns,
    trips,
    ticketDrafts,
    shows,
    notes,
    noteItems,
    tasks,
    paymentRefusals,
    bankDebits,
    repeatAnswers,
    vaultCategories,
    vaultDocuments,
    usageDays,
    usageAppDays,
    ledgerTransactionsRefundOf,
    ledgerTransactionsSplitOf,
    transactionSourcesOneRole,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName('notes', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('note_items', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('usage_days', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('usage_app_days', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$JobCheckpointsTableCreateCompanionBuilder = JobCheckpointsCompanion Function({
  required String kind,
  required int step,
  Value<int> resumes,
  required int updatedAt,
  Value<int> rowid,
});
typedef $$JobCheckpointsTableUpdateCompanionBuilder = JobCheckpointsCompanion Function({
  Value<String> kind,
  Value<int> step,
  Value<int> resumes,
  Value<int> updatedAt,
  Value<int> rowid,
});

class $$JobCheckpointsTableFilterComposer extends Composer<_$AppDatabase, $JobCheckpointsTable> {
  $$JobCheckpointsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get step => $composableBuilder(column: $table.step, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get resumes =>
      $composableBuilder(column: $table.resumes, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$JobCheckpointsTableOrderingComposer extends Composer<_$AppDatabase, $JobCheckpointsTable> {
  $$JobCheckpointsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get step =>
      $composableBuilder(column: $table.step, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get resumes =>
      $composableBuilder(column: $table.resumes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$JobCheckpointsTableAnnotationComposer extends Composer<_$AppDatabase, $JobCheckpointsTable> {
  $$JobCheckpointsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get step => $composableBuilder(column: $table.step, builder: (column) => column);

  GeneratedColumn<int> get resumes => $composableBuilder(column: $table.resumes, builder: (column) => column);

  GeneratedColumn<int> get updatedAt => $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$JobCheckpointsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $JobCheckpointsTable,
          JobCheckpoint,
          $$JobCheckpointsTableFilterComposer,
          $$JobCheckpointsTableOrderingComposer,
          $$JobCheckpointsTableAnnotationComposer,
          $$JobCheckpointsTableCreateCompanionBuilder,
          $$JobCheckpointsTableUpdateCompanionBuilder,
          (JobCheckpoint, BaseReferences<_$AppDatabase, $JobCheckpointsTable, JobCheckpoint>),
          JobCheckpoint,
          PrefetchHooks Function()
        > {
  $$JobCheckpointsTableTableManager(_$AppDatabase db, $JobCheckpointsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$JobCheckpointsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$JobCheckpointsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$JobCheckpointsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> kind = const Value.absent(),
            Value<int> step = const Value.absent(),
            Value<int> resumes = const Value.absent(),
            Value<int> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => JobCheckpointsCompanion(kind: kind, step: step, resumes: resumes, updatedAt: updatedAt, rowid: rowid),
          createCompanionCallback:
              ({
                required String kind,
                required int step,
                Value<int> resumes = const Value.absent(),
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => JobCheckpointsCompanion.insert(
                kind: kind,
                step: step,
                resumes: resumes,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$JobCheckpointsTable, JobCheckpoint>(table),
                  BaseReferences<_$AppDatabase, $JobCheckpointsTable, JobCheckpoint>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$JobCheckpointsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $JobCheckpointsTable,
      JobCheckpoint,
      $$JobCheckpointsTableFilterComposer,
      $$JobCheckpointsTableOrderingComposer,
      $$JobCheckpointsTableAnnotationComposer,
      $$JobCheckpointsTableCreateCompanionBuilder,
      $$JobCheckpointsTableUpdateCompanionBuilder,
      (JobCheckpoint, BaseReferences<_$AppDatabase, $JobCheckpointsTable, JobCheckpoint>),
      JobCheckpoint,
      PrefetchHooks Function()
    >;
typedef $$AppSettingsTableCreateCompanionBuilder = AppSettingsCompanion Function({
  required String key,
  required String value,
  required int updatedAt,
  Value<int> rowid,
});
typedef $$AppSettingsTableUpdateCompanionBuilder = AppSettingsCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> updatedAt,
  Value<int> rowid,
});

class $$AppSettingsTableFilterComposer extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$AppSettingsTableOrderingComposer extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$AppSettingsTableAnnotationComposer extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key => $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value => $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<int> get updatedAt => $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$AppSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppSettingsTable,
          AppSetting,
          $$AppSettingsTableFilterComposer,
          $$AppSettingsTableOrderingComposer,
          $$AppSettingsTableAnnotationComposer,
          $$AppSettingsTableCreateCompanionBuilder,
          $$AppSettingsTableUpdateCompanionBuilder,
          (AppSetting, BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>),
          AppSetting,
          PrefetchHooks Function()
        > {
  $$AppSettingsTableTableManager(_$AppDatabase db, $AppSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$AppSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$AppSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$AppSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => AppSettingsCompanion(key: key, value: value, updatedAt: updatedAt, rowid: rowid),
          createCompanionCallback: ({
            required String key,
            required String value,
            required int updatedAt,
            Value<int> rowid = const Value.absent(),
          }) => AppSettingsCompanion.insert(key: key, value: value, updatedAt: updatedAt, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AppSettingsTable, AppSetting>(table),
                  BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppSettingsTable,
      AppSetting,
      $$AppSettingsTableFilterComposer,
      $$AppSettingsTableOrderingComposer,
      $$AppSettingsTableAnnotationComposer,
      $$AppSettingsTableCreateCompanionBuilder,
      $$AppSettingsTableUpdateCompanionBuilder,
      (AppSetting, BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>),
      AppSetting,
      PrefetchHooks Function()
    >;
typedef $$AccountsTableCreateCompanionBuilder = AccountsCompanion Function({
  required String id,
  required String kind,
  required String name,
  Value<String?> bankName,
  Value<String?> bankCode,
  Value<String?> last4,
  Value<int?> billDueDay,
  Value<int?> billPayDays,
  Value<String?> alertEmail,
  Value<bool> isDefault,
  Value<bool> forFamily,
  required int createdAt,
  Value<int?> removedAt,
  Value<int> rowid,
});
typedef $$AccountsTableUpdateCompanionBuilder = AccountsCompanion Function({
  Value<String> id,
  Value<String> kind,
  Value<String> name,
  Value<String?> bankName,
  Value<String?> bankCode,
  Value<String?> last4,
  Value<int?> billDueDay,
  Value<int?> billPayDays,
  Value<String?> alertEmail,
  Value<bool> isDefault,
  Value<bool> forFamily,
  Value<int> createdAt,
  Value<int?> removedAt,
  Value<int> rowid,
});

final class $$AccountsTableReferences extends BaseReferences<_$AppDatabase, $AccountsTable, Account> {
  $$AccountsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$OwnUpiIdsTable, List<UpiIdRow>> _ownUpiIdsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.ownUpiIds, aliasName: 'accounts__id__own_upi_ids__account_id');

  $$OwnUpiIdsTableProcessedTableManager get ownUpiIdsRefs {
    final manager = $$OwnUpiIdsTableTableManager(
      $_db,
      $_db.ownUpiIds,
    ).filter((f) => f.accountId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_ownUpiIdsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$CategoriesTable, List<Category>> _categoriesRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.categories, aliasName: 'accounts__id__categories__account_id');

  $$CategoriesTableProcessedTableManager get categoriesRefs {
    final manager = $$CategoriesTableTableManager(
      $_db,
      $_db.categories,
    ).filter((f) => f.accountId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_categoriesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$LoansTable, List<Loan>> _loansRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.loans, aliasName: 'accounts__id__loans__account_id');

  $$LoansTableProcessedTableManager get loansRefs {
    final manager = $$LoansTableTableManager(
      $_db,
      $_db.loans,
    ).filter((f) => f.accountId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_loansRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$PostingsTable, List<Posting>> _postingsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.postings, aliasName: 'accounts__id__postings__account_id');

  $$PostingsTableProcessedTableManager get postingsRefs {
    final manager = $$PostingsTableTableManager(
      $_db,
      $_db.postings,
    ).filter((f) => f.accountId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_postingsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$BalanceCheckpointsTable, List<BalanceCheckpoint>> _balanceCheckpointsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(db.balanceCheckpoints, aliasName: 'accounts__id__balance_checkpoints__account_id');

  $$BalanceCheckpointsTableProcessedTableManager get balanceCheckpointsRefs {
    final manager = $$BalanceCheckpointsTableTableManager(
      $_db,
      $_db.balanceCheckpoints,
    ).filter((f) => f.accountId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_balanceCheckpointsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$AccountsTableFilterComposer extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get bankName =>
      $composableBuilder(column: $table.bankName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get bankCode =>
      $composableBuilder(column: $table.bankCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get last4 =>
      $composableBuilder(column: $table.last4, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get billDueDay =>
      $composableBuilder(column: $table.billDueDay, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get billPayDays =>
      $composableBuilder(column: $table.billPayDays, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get alertEmail =>
      $composableBuilder(column: $table.alertEmail, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isDefault =>
      $composableBuilder(column: $table.isDefault, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get forFamily =>
      $composableBuilder(column: $table.forFamily, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get removedAt =>
      $composableBuilder(column: $table.removedAt, builder: (column) => ColumnFilters(column));

  Expression<bool> ownUpiIdsRefs(Expression<bool> Function($$OwnUpiIdsTableFilterComposer f) f) {
    final $$OwnUpiIdsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.ownUpiIds,
      getReferencedColumn: (t) => t.accountId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OwnUpiIdsTableFilterComposer(
            $db: $db,
            $table: $db.ownUpiIds,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> categoriesRefs(Expression<bool> Function($$CategoriesTableFilterComposer f) f) {
    final $$CategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.accountId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CategoriesTableFilterComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> loansRefs(Expression<bool> Function($$LoansTableFilterComposer f) f) {
    final $$LoansTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.loans,
      getReferencedColumn: (t) => t.accountId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LoansTableFilterComposer(
            $db: $db,
            $table: $db.loans,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> postingsRefs(Expression<bool> Function($$PostingsTableFilterComposer f) f) {
    final $$PostingsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.postings,
      getReferencedColumn: (t) => t.accountId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PostingsTableFilterComposer(
            $db: $db,
            $table: $db.postings,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> balanceCheckpointsRefs(Expression<bool> Function($$BalanceCheckpointsTableFilterComposer f) f) {
    final $$BalanceCheckpointsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.balanceCheckpoints,
      getReferencedColumn: (t) => t.accountId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$BalanceCheckpointsTableFilterComposer(
            $db: $db,
            $table: $db.balanceCheckpoints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AccountsTableOrderingComposer extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get bankName =>
      $composableBuilder(column: $table.bankName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get bankCode =>
      $composableBuilder(column: $table.bankCode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get last4 =>
      $composableBuilder(column: $table.last4, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get billDueDay =>
      $composableBuilder(column: $table.billDueDay, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get billPayDays =>
      $composableBuilder(column: $table.billPayDays, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get alertEmail =>
      $composableBuilder(column: $table.alertEmail, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isDefault =>
      $composableBuilder(column: $table.isDefault, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get forFamily =>
      $composableBuilder(column: $table.forFamily, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get removedAt =>
      $composableBuilder(column: $table.removedAt, builder: (column) => ColumnOrderings(column));
}

class $$AccountsTableAnnotationComposer extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get bankName => $composableBuilder(column: $table.bankName, builder: (column) => column);

  GeneratedColumn<String> get bankCode => $composableBuilder(column: $table.bankCode, builder: (column) => column);

  GeneratedColumn<String> get last4 => $composableBuilder(column: $table.last4, builder: (column) => column);

  GeneratedColumn<int> get billDueDay => $composableBuilder(column: $table.billDueDay, builder: (column) => column);

  GeneratedColumn<int> get billPayDays => $composableBuilder(column: $table.billPayDays, builder: (column) => column);

  GeneratedColumn<String> get alertEmail => $composableBuilder(column: $table.alertEmail, builder: (column) => column);

  GeneratedColumn<bool> get isDefault => $composableBuilder(column: $table.isDefault, builder: (column) => column);

  GeneratedColumn<bool> get forFamily => $composableBuilder(column: $table.forFamily, builder: (column) => column);

  GeneratedColumn<int> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get removedAt => $composableBuilder(column: $table.removedAt, builder: (column) => column);

  Expression<T> ownUpiIdsRefs<T extends Object>(Expression<T> Function($$OwnUpiIdsTableAnnotationComposer a) f) {
    final $$OwnUpiIdsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.ownUpiIds,
      getReferencedColumn: (t) => t.accountId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OwnUpiIdsTableAnnotationComposer(
            $db: $db,
            $table: $db.ownUpiIds,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> categoriesRefs<T extends Object>(Expression<T> Function($$CategoriesTableAnnotationComposer a) f) {
    final $$CategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.accountId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> loansRefs<T extends Object>(Expression<T> Function($$LoansTableAnnotationComposer a) f) {
    final $$LoansTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.loans,
      getReferencedColumn: (t) => t.accountId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LoansTableAnnotationComposer(
            $db: $db,
            $table: $db.loans,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> postingsRefs<T extends Object>(Expression<T> Function($$PostingsTableAnnotationComposer a) f) {
    final $$PostingsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.postings,
      getReferencedColumn: (t) => t.accountId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PostingsTableAnnotationComposer(
            $db: $db,
            $table: $db.postings,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> balanceCheckpointsRefs<T extends Object>(
    Expression<T> Function($$BalanceCheckpointsTableAnnotationComposer a) f,
  ) {
    final $$BalanceCheckpointsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.balanceCheckpoints,
      getReferencedColumn: (t) => t.accountId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$BalanceCheckpointsTableAnnotationComposer(
            $db: $db,
            $table: $db.balanceCheckpoints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AccountsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AccountsTable,
          Account,
          $$AccountsTableFilterComposer,
          $$AccountsTableOrderingComposer,
          $$AccountsTableAnnotationComposer,
          $$AccountsTableCreateCompanionBuilder,
          $$AccountsTableUpdateCompanionBuilder,
          (Account, $$AccountsTableReferences),
          Account,
          PrefetchHooks Function({
            bool ownUpiIdsRefs,
            bool categoriesRefs,
            bool loansRefs,
            bool postingsRefs,
            bool balanceCheckpointsRefs,
          })
        > {
  $$AccountsTableTableManager(_$AppDatabase db, $AccountsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$AccountsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$AccountsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$AccountsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> bankName = const Value.absent(),
                Value<String?> bankCode = const Value.absent(),
                Value<String?> last4 = const Value.absent(),
                Value<int?> billDueDay = const Value.absent(),
                Value<int?> billPayDays = const Value.absent(),
                Value<String?> alertEmail = const Value.absent(),
                Value<bool> isDefault = const Value.absent(),
                Value<bool> forFamily = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int?> removedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AccountsCompanion(
                id: id,
                kind: kind,
                name: name,
                bankName: bankName,
                bankCode: bankCode,
                last4: last4,
                billDueDay: billDueDay,
                billPayDays: billPayDays,
                alertEmail: alertEmail,
                isDefault: isDefault,
                forFamily: forFamily,
                createdAt: createdAt,
                removedAt: removedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String kind,
                required String name,
                Value<String?> bankName = const Value.absent(),
                Value<String?> bankCode = const Value.absent(),
                Value<String?> last4 = const Value.absent(),
                Value<int?> billDueDay = const Value.absent(),
                Value<int?> billPayDays = const Value.absent(),
                Value<String?> alertEmail = const Value.absent(),
                Value<bool> isDefault = const Value.absent(),
                Value<bool> forFamily = const Value.absent(),
                required int createdAt,
                Value<int?> removedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AccountsCompanion.insert(
                id: id,
                kind: kind,
                name: name,
                bankName: bankName,
                bankCode: bankCode,
                last4: last4,
                billDueDay: billDueDay,
                billPayDays: billPayDays,
                alertEmail: alertEmail,
                isDefault: isDefault,
                forFamily: forFamily,
                createdAt: createdAt,
                removedAt: removedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable<$AccountsTable, Account>(table), $$AccountsTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback:
              ({
                ownUpiIdsRefs = false,
                categoriesRefs = false,
                loansRefs = false,
                postingsRefs = false,
                balanceCheckpointsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (ownUpiIdsRefs) db.ownUpiIds,
                    if (categoriesRefs) db.categories,
                    if (loansRefs) db.loans,
                    if (postingsRefs) db.postings,
                    if (balanceCheckpointsRefs) db.balanceCheckpoints,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (ownUpiIdsRefs)
                        await $_getPrefetchedDataByColumns<Account, $AccountsTable, UpiIdRow, $OwnUpiIdsTable>(
                          currentTable: table,
                          referencedTable: $$AccountsTableReferences._ownUpiIdsRefsTable(db),
                          managerFromTypedResult: (p0) => $$AccountsTableReferences(db, table, p0).ownUpiIdsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'account_id',
                          typedResults: items,
                        ),
                      if (categoriesRefs)
                        await $_getPrefetchedDataByColumns<Account, $AccountsTable, Category, $CategoriesTable>(
                          currentTable: table,
                          referencedTable: $$AccountsTableReferences._categoriesRefsTable(db),
                          managerFromTypedResult: (p0) => $$AccountsTableReferences(db, table, p0).categoriesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'account_id',
                          typedResults: items,
                        ),
                      if (loansRefs)
                        await $_getPrefetchedDataByColumns<Account, $AccountsTable, Loan, $LoansTable>(
                          currentTable: table,
                          referencedTable: $$AccountsTableReferences._loansRefsTable(db),
                          managerFromTypedResult: (p0) => $$AccountsTableReferences(db, table, p0).loansRefs,
                          currentColumn: 'id',
                          referencedColumn: 'account_id',
                          typedResults: items,
                        ),
                      if (postingsRefs)
                        await $_getPrefetchedDataByColumns<Account, $AccountsTable, Posting, $PostingsTable>(
                          currentTable: table,
                          referencedTable: $$AccountsTableReferences._postingsRefsTable(db),
                          managerFromTypedResult: (p0) => $$AccountsTableReferences(db, table, p0).postingsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'account_id',
                          typedResults: items,
                        ),
                      if (balanceCheckpointsRefs)
                        await $_getPrefetchedDataByColumns<
                          Account,
                          $AccountsTable,
                          BalanceCheckpoint,
                          $BalanceCheckpointsTable
                        >(
                          currentTable: table,
                          referencedTable: $$AccountsTableReferences._balanceCheckpointsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$AccountsTableReferences(db, table, p0).balanceCheckpointsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'account_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$AccountsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AccountsTable,
      Account,
      $$AccountsTableFilterComposer,
      $$AccountsTableOrderingComposer,
      $$AccountsTableAnnotationComposer,
      $$AccountsTableCreateCompanionBuilder,
      $$AccountsTableUpdateCompanionBuilder,
      (Account, $$AccountsTableReferences),
      Account,
      PrefetchHooks Function({
        bool ownUpiIdsRefs,
        bool categoriesRefs,
        bool loansRefs,
        bool postingsRefs,
        bool balanceCheckpointsRefs,
      })
    >;
typedef $$OwnUpiIdsTableCreateCompanionBuilder = OwnUpiIdsCompanion Function({
  required String upiId,
  required String accountId,
  required int shownAt,
  required int createdAt,
  Value<int> rowid,
});
typedef $$OwnUpiIdsTableUpdateCompanionBuilder = OwnUpiIdsCompanion Function({
  Value<String> upiId,
  Value<String> accountId,
  Value<int> shownAt,
  Value<int> createdAt,
  Value<int> rowid,
});

final class $$OwnUpiIdsTableReferences extends BaseReferences<_$AppDatabase, $OwnUpiIdsTable, UpiIdRow> {
  $$OwnUpiIdsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $AccountsTable _accountIdTable(_$AppDatabase db) =>
      db.accounts.createAlias('own_upi_ids__account_id__accounts__id');

  $$AccountsTableProcessedTableManager get accountId {
    final $_column = $_itemColumn<String>('account_id')!;

    final manager = $$AccountsTableTableManager($_db, $_db.accounts).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$OwnUpiIdsTableFilterComposer extends Composer<_$AppDatabase, $OwnUpiIdsTable> {
  $$OwnUpiIdsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get upiId =>
      $composableBuilder(column: $table.upiId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get shownAt =>
      $composableBuilder(column: $table.shownAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  $$AccountsTableFilterComposer get accountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OwnUpiIdsTableOrderingComposer extends Composer<_$AppDatabase, $OwnUpiIdsTable> {
  $$OwnUpiIdsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get upiId =>
      $composableBuilder(column: $table.upiId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get shownAt =>
      $composableBuilder(column: $table.shownAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  $$AccountsTableOrderingComposer get accountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$AccountsTableOrderingComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OwnUpiIdsTableAnnotationComposer extends Composer<_$AppDatabase, $OwnUpiIdsTable> {
  $$OwnUpiIdsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get upiId => $composableBuilder(column: $table.upiId, builder: (column) => column);

  GeneratedColumn<int> get shownAt => $composableBuilder(column: $table.shownAt, builder: (column) => column);

  GeneratedColumn<int> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$AccountsTableAnnotationComposer get accountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OwnUpiIdsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OwnUpiIdsTable,
          UpiIdRow,
          $$OwnUpiIdsTableFilterComposer,
          $$OwnUpiIdsTableOrderingComposer,
          $$OwnUpiIdsTableAnnotationComposer,
          $$OwnUpiIdsTableCreateCompanionBuilder,
          $$OwnUpiIdsTableUpdateCompanionBuilder,
          (UpiIdRow, $$OwnUpiIdsTableReferences),
          UpiIdRow,
          PrefetchHooks Function({bool accountId})
        > {
  $$OwnUpiIdsTableTableManager(_$AppDatabase db, $OwnUpiIdsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$OwnUpiIdsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$OwnUpiIdsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$OwnUpiIdsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> upiId = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<int> shownAt = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OwnUpiIdsCompanion(
                upiId: upiId,
                accountId: accountId,
                shownAt: shownAt,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String upiId,
                required String accountId,
                required int shownAt,
                required int createdAt,
                Value<int> rowid = const Value.absent(),
              }) => OwnUpiIdsCompanion.insert(
                upiId: upiId,
                accountId: accountId,
                shownAt: shownAt,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable<$OwnUpiIdsTable, UpiIdRow>(table), $$OwnUpiIdsTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: ({accountId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (accountId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.accountId,
                        referencedTable: $$OwnUpiIdsTableReferences._accountIdTable(db),
                        referencedColumn: $$OwnUpiIdsTableReferences._accountIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$OwnUpiIdsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OwnUpiIdsTable,
      UpiIdRow,
      $$OwnUpiIdsTableFilterComposer,
      $$OwnUpiIdsTableOrderingComposer,
      $$OwnUpiIdsTableAnnotationComposer,
      $$OwnUpiIdsTableCreateCompanionBuilder,
      $$OwnUpiIdsTableUpdateCompanionBuilder,
      (UpiIdRow, $$OwnUpiIdsTableReferences),
      UpiIdRow,
      PrefetchHooks Function({bool accountId})
    >;
typedef $$CategoriesTableCreateCompanionBuilder = CategoriesCompanion Function({
  required String accountId,
  required int colour,
  required String icon,
  required int sortOrder,
  Value<int> rowid,
});
typedef $$CategoriesTableUpdateCompanionBuilder = CategoriesCompanion Function({
  Value<String> accountId,
  Value<int> colour,
  Value<String> icon,
  Value<int> sortOrder,
  Value<int> rowid,
});

final class $$CategoriesTableReferences extends BaseReferences<_$AppDatabase, $CategoriesTable, Category> {
  $$CategoriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $AccountsTable _accountIdTable(_$AppDatabase db) =>
      db.accounts.createAlias('categories__account_id__accounts__id');

  $$AccountsTableProcessedTableManager get accountId {
    final $_column = $_itemColumn<String>('account_id')!;

    final manager = $$AccountsTableTableManager($_db, $_db.accounts).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$CategoriesTableFilterComposer extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get colour =>
      $composableBuilder(column: $table.colour, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get icon => $composableBuilder(column: $table.icon, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => ColumnFilters(column));

  $$AccountsTableFilterComposer get accountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CategoriesTableOrderingComposer extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get colour =>
      $composableBuilder(column: $table.colour, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => ColumnOrderings(column));

  $$AccountsTableOrderingComposer get accountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$AccountsTableOrderingComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CategoriesTableAnnotationComposer extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get colour => $composableBuilder(column: $table.colour, builder: (column) => column);

  GeneratedColumn<String> get icon => $composableBuilder(column: $table.icon, builder: (column) => column);

  GeneratedColumn<int> get sortOrder => $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  $$AccountsTableAnnotationComposer get accountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CategoriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CategoriesTable,
          Category,
          $$CategoriesTableFilterComposer,
          $$CategoriesTableOrderingComposer,
          $$CategoriesTableAnnotationComposer,
          $$CategoriesTableCreateCompanionBuilder,
          $$CategoriesTableUpdateCompanionBuilder,
          (Category, $$CategoriesTableReferences),
          Category,
          PrefetchHooks Function({bool accountId})
        > {
  $$CategoriesTableTableManager(_$AppDatabase db, $CategoriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$CategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$CategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$CategoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<int> colour = const Value.absent(),
                Value<String> icon = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CategoriesCompanion(
                accountId: accountId,
                colour: colour,
                icon: icon,
                sortOrder: sortOrder,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required int colour,
                required String icon,
                required int sortOrder,
                Value<int> rowid = const Value.absent(),
              }) => CategoriesCompanion.insert(
                accountId: accountId,
                colour: colour,
                icon: icon,
                sortOrder: sortOrder,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable<$CategoriesTable, Category>(table), $$CategoriesTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: ({accountId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (accountId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.accountId,
                        referencedTable: $$CategoriesTableReferences._accountIdTable(db),
                        referencedColumn: $$CategoriesTableReferences._accountIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$CategoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CategoriesTable,
      Category,
      $$CategoriesTableFilterComposer,
      $$CategoriesTableOrderingComposer,
      $$CategoriesTableAnnotationComposer,
      $$CategoriesTableCreateCompanionBuilder,
      $$CategoriesTableUpdateCompanionBuilder,
      (Category, $$CategoriesTableReferences),
      Category,
      PrefetchHooks Function({bool accountId})
    >;
typedef $$LedgerTransactionsTableCreateCompanionBuilder = LedgerTransactionsCompanion Function({
  required String id,
  required String kind,
  Value<String?> paymentMethod,
  Value<String?> channel,
  required int occurredAt,
  required String localDate,
  Value<String?> merchant,
  Value<String?> note,
  Value<String?> refundOf,
  Value<String?> splitOf,
  Value<bool> notMine,
  required int revision,
  required int createdAt,
  required int updatedAt,
  Value<int?> deletedAt,
  Value<int> rowid,
});
typedef $$LedgerTransactionsTableUpdateCompanionBuilder = LedgerTransactionsCompanion Function({
  Value<String> id,
  Value<String> kind,
  Value<String?> paymentMethod,
  Value<String?> channel,
  Value<int> occurredAt,
  Value<String> localDate,
  Value<String?> merchant,
  Value<String?> note,
  Value<String?> refundOf,
  Value<String?> splitOf,
  Value<bool> notMine,
  Value<int> revision,
  Value<int> createdAt,
  Value<int> updatedAt,
  Value<int?> deletedAt,
  Value<int> rowid,
});

final class $$LedgerTransactionsTableReferences
    extends BaseReferences<_$AppDatabase, $LedgerTransactionsTable, LedgerTransaction> {
  $$LedgerTransactionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $LedgerTransactionsTable _refundOfTable(_$AppDatabase db) =>
      db.ledgerTransactions.createAlias('ledger_transactions__refund_of__ledger_transactions__id');

  $$LedgerTransactionsTableProcessedTableManager? get refundOf {
    final $_column = $_itemColumn<String>('refund_of');
    if ($_column == null) return null;
    final manager = $$LedgerTransactionsTableTableManager(
      $_db,
      $_db.ledgerTransactions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_refundOfTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $LedgerTransactionsTable _splitOfTable(_$AppDatabase db) =>
      db.ledgerTransactions.createAlias('ledger_transactions__split_of__ledger_transactions__id');

  $$LedgerTransactionsTableProcessedTableManager? get splitOf {
    final $_column = $_itemColumn<String>('split_of');
    if ($_column == null) return null;
    final manager = $$LedgerTransactionsTableTableManager(
      $_db,
      $_db.ledgerTransactions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_splitOfTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$PostingsTable, List<Posting>> _postingsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.postings, aliasName: 'ledger_transactions__id__postings__transaction_id');

  $$PostingsTableProcessedTableManager get postingsRefs {
    final manager = $$PostingsTableTableManager(
      $_db,
      $_db.postings,
    ).filter((f) => f.transactionId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_postingsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$TransactionRevisionsTable, List<TransactionRevision>> _transactionRevisionsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.transactionRevisions,
    aliasName: 'ledger_transactions__id__transaction_revisions__transaction_id',
  );

  $$TransactionRevisionsTableProcessedTableManager get transactionRevisionsRefs {
    final manager = $$TransactionRevisionsTableTableManager(
      $_db,
      $_db.transactionRevisions,
    ).filter((f) => f.transactionId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_transactionRevisionsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$LedgerTransactionsTableFilterComposer extends Composer<_$AppDatabase, $LedgerTransactionsTable> {
  $$LedgerTransactionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get paymentMethod =>
      $composableBuilder(column: $table.paymentMethod, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get channel =>
      $composableBuilder(column: $table.channel, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get occurredAt =>
      $composableBuilder(column: $table.occurredAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get localDate =>
      $composableBuilder(column: $table.localDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get merchant =>
      $composableBuilder(column: $table.merchant, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get note => $composableBuilder(column: $table.note, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get notMine =>
      $composableBuilder(column: $table.notMine, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  $$LedgerTransactionsTableFilterComposer get refundOf {
    final $$LedgerTransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.refundOf,
      referencedTable: $db.ledgerTransactions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LedgerTransactionsTableFilterComposer(
            $db: $db,
            $table: $db.ledgerTransactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$LedgerTransactionsTableFilterComposer get splitOf {
    final $$LedgerTransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.splitOf,
      referencedTable: $db.ledgerTransactions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LedgerTransactionsTableFilterComposer(
            $db: $db,
            $table: $db.ledgerTransactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> postingsRefs(Expression<bool> Function($$PostingsTableFilterComposer f) f) {
    final $$PostingsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.postings,
      getReferencedColumn: (t) => t.transactionId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PostingsTableFilterComposer(
            $db: $db,
            $table: $db.postings,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> transactionRevisionsRefs(Expression<bool> Function($$TransactionRevisionsTableFilterComposer f) f) {
    final $$TransactionRevisionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactionRevisions,
      getReferencedColumn: (t) => t.transactionId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TransactionRevisionsTableFilterComposer(
            $db: $db,
            $table: $db.transactionRevisions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$LedgerTransactionsTableOrderingComposer extends Composer<_$AppDatabase, $LedgerTransactionsTable> {
  $$LedgerTransactionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get paymentMethod =>
      $composableBuilder(column: $table.paymentMethod, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get channel =>
      $composableBuilder(column: $table.channel, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get occurredAt =>
      $composableBuilder(column: $table.occurredAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get localDate =>
      $composableBuilder(column: $table.localDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get merchant =>
      $composableBuilder(column: $table.merchant, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get notMine =>
      $composableBuilder(column: $table.notMine, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  $$LedgerTransactionsTableOrderingComposer get refundOf {
    final $$LedgerTransactionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.refundOf,
      referencedTable: $db.ledgerTransactions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LedgerTransactionsTableOrderingComposer(
            $db: $db,
            $table: $db.ledgerTransactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$LedgerTransactionsTableOrderingComposer get splitOf {
    final $$LedgerTransactionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.splitOf,
      referencedTable: $db.ledgerTransactions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LedgerTransactionsTableOrderingComposer(
            $db: $db,
            $table: $db.ledgerTransactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LedgerTransactionsTableAnnotationComposer extends Composer<_$AppDatabase, $LedgerTransactionsTable> {
  $$LedgerTransactionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get paymentMethod =>
      $composableBuilder(column: $table.paymentMethod, builder: (column) => column);

  GeneratedColumn<String> get channel => $composableBuilder(column: $table.channel, builder: (column) => column);

  GeneratedColumn<int> get occurredAt => $composableBuilder(column: $table.occurredAt, builder: (column) => column);

  GeneratedColumn<String> get localDate => $composableBuilder(column: $table.localDate, builder: (column) => column);

  GeneratedColumn<String> get merchant => $composableBuilder(column: $table.merchant, builder: (column) => column);

  GeneratedColumn<String> get note => $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<bool> get notMine => $composableBuilder(column: $table.notMine, builder: (column) => column);

  GeneratedColumn<int> get revision => $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<int> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt => $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get deletedAt => $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  $$LedgerTransactionsTableAnnotationComposer get refundOf {
    final $$LedgerTransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.refundOf,
      referencedTable: $db.ledgerTransactions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LedgerTransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.ledgerTransactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$LedgerTransactionsTableAnnotationComposer get splitOf {
    final $$LedgerTransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.splitOf,
      referencedTable: $db.ledgerTransactions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LedgerTransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.ledgerTransactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> postingsRefs<T extends Object>(Expression<T> Function($$PostingsTableAnnotationComposer a) f) {
    final $$PostingsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.postings,
      getReferencedColumn: (t) => t.transactionId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PostingsTableAnnotationComposer(
            $db: $db,
            $table: $db.postings,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> transactionRevisionsRefs<T extends Object>(
    Expression<T> Function($$TransactionRevisionsTableAnnotationComposer a) f,
  ) {
    final $$TransactionRevisionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactionRevisions,
      getReferencedColumn: (t) => t.transactionId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TransactionRevisionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactionRevisions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$LedgerTransactionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LedgerTransactionsTable,
          LedgerTransaction,
          $$LedgerTransactionsTableFilterComposer,
          $$LedgerTransactionsTableOrderingComposer,
          $$LedgerTransactionsTableAnnotationComposer,
          $$LedgerTransactionsTableCreateCompanionBuilder,
          $$LedgerTransactionsTableUpdateCompanionBuilder,
          (LedgerTransaction, $$LedgerTransactionsTableReferences),
          LedgerTransaction,
          PrefetchHooks Function({bool refundOf, bool splitOf, bool postingsRefs, bool transactionRevisionsRefs})
        > {
  $$LedgerTransactionsTableTableManager(_$AppDatabase db, $LedgerTransactionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$LedgerTransactionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$LedgerTransactionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$LedgerTransactionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String?> paymentMethod = const Value.absent(),
                Value<String?> channel = const Value.absent(),
                Value<int> occurredAt = const Value.absent(),
                Value<String> localDate = const Value.absent(),
                Value<String?> merchant = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String?> refundOf = const Value.absent(),
                Value<String?> splitOf = const Value.absent(),
                Value<bool> notMine = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LedgerTransactionsCompanion(
                id: id,
                kind: kind,
                paymentMethod: paymentMethod,
                channel: channel,
                occurredAt: occurredAt,
                localDate: localDate,
                merchant: merchant,
                note: note,
                refundOf: refundOf,
                splitOf: splitOf,
                notMine: notMine,
                revision: revision,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String kind,
                Value<String?> paymentMethod = const Value.absent(),
                Value<String?> channel = const Value.absent(),
                required int occurredAt,
                required String localDate,
                Value<String?> merchant = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String?> refundOf = const Value.absent(),
                Value<String?> splitOf = const Value.absent(),
                Value<bool> notMine = const Value.absent(),
                required int revision,
                required int createdAt,
                required int updatedAt,
                Value<int?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LedgerTransactionsCompanion.insert(
                id: id,
                kind: kind,
                paymentMethod: paymentMethod,
                channel: channel,
                occurredAt: occurredAt,
                localDate: localDate,
                merchant: merchant,
                note: note,
                refundOf: refundOf,
                splitOf: splitOf,
                notMine: notMine,
                revision: revision,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LedgerTransactionsTable, LedgerTransaction>(table),
                  $$LedgerTransactionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({refundOf = false, splitOf = false, postingsRefs = false, transactionRevisionsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (postingsRefs) db.postings,
                    if (transactionRevisionsRefs) db.transactionRevisions,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (refundOf) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.refundOf,
                            referencedTable: $$LedgerTransactionsTableReferences._refundOfTable(db),
                            referencedColumn: $$LedgerTransactionsTableReferences._refundOfTable(db).id,
                          ) as T;
                        }
                        if (splitOf) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.splitOf,
                            referencedTable: $$LedgerTransactionsTableReferences._splitOfTable(db),
                            referencedColumn: $$LedgerTransactionsTableReferences._splitOfTable(db).id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (postingsRefs)
                        await $_getPrefetchedDataByColumns<
                          LedgerTransaction,
                          $LedgerTransactionsTable,
                          Posting,
                          $PostingsTable
                        >(
                          currentTable: table,
                          referencedTable: $$LedgerTransactionsTableReferences._postingsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$LedgerTransactionsTableReferences(db, table, p0).postingsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'transaction_id',
                          typedResults: items,
                        ),
                      if (transactionRevisionsRefs)
                        await $_getPrefetchedDataByColumns<
                          LedgerTransaction,
                          $LedgerTransactionsTable,
                          TransactionRevision,
                          $TransactionRevisionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$LedgerTransactionsTableReferences._transactionRevisionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$LedgerTransactionsTableReferences(db, table, p0).transactionRevisionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'transaction_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$LedgerTransactionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LedgerTransactionsTable,
      LedgerTransaction,
      $$LedgerTransactionsTableFilterComposer,
      $$LedgerTransactionsTableOrderingComposer,
      $$LedgerTransactionsTableAnnotationComposer,
      $$LedgerTransactionsTableCreateCompanionBuilder,
      $$LedgerTransactionsTableUpdateCompanionBuilder,
      (LedgerTransaction, $$LedgerTransactionsTableReferences),
      LedgerTransaction,
      PrefetchHooks Function({bool refundOf, bool splitOf, bool postingsRefs, bool transactionRevisionsRefs})
    >;
typedef $$PeopleTableCreateCompanionBuilder = PeopleCompanion Function({
  required String id,
  required String name,
  required int createdAt,
  Value<int> rowid,
});
typedef $$PeopleTableUpdateCompanionBuilder = PeopleCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<int> createdAt,
  Value<int> rowid,
});

final class $$PeopleTableReferences extends BaseReferences<_$AppDatabase, $PeopleTable, Person> {
  $$PeopleTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$LoansTable, List<Loan>> _loansRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.loans, aliasName: 'people__id__loans__person_id');

  $$LoansTableProcessedTableManager get loansRefs {
    final manager = $$LoansTableTableManager(
      $_db,
      $_db.loans,
    ).filter((f) => f.personId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_loansRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$PeopleTableFilterComposer extends Composer<_$AppDatabase, $PeopleTable> {
  $$PeopleTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  Expression<bool> loansRefs(Expression<bool> Function($$LoansTableFilterComposer f) f) {
    final $$LoansTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.loans,
      getReferencedColumn: (t) => t.personId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LoansTableFilterComposer(
            $db: $db,
            $table: $db.loans,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PeopleTableOrderingComposer extends Composer<_$AppDatabase, $PeopleTable> {
  $$PeopleTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$PeopleTableAnnotationComposer extends Composer<_$AppDatabase, $PeopleTable> {
  $$PeopleTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> loansRefs<T extends Object>(Expression<T> Function($$LoansTableAnnotationComposer a) f) {
    final $$LoansTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.loans,
      getReferencedColumn: (t) => t.personId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LoansTableAnnotationComposer(
            $db: $db,
            $table: $db.loans,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PeopleTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PeopleTable,
          Person,
          $$PeopleTableFilterComposer,
          $$PeopleTableOrderingComposer,
          $$PeopleTableAnnotationComposer,
          $$PeopleTableCreateCompanionBuilder,
          $$PeopleTableUpdateCompanionBuilder,
          (Person, $$PeopleTableReferences),
          Person,
          PrefetchHooks Function({bool loansRefs})
        > {
  $$PeopleTableTableManager(_$AppDatabase db, $PeopleTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$PeopleTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$PeopleTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$PeopleTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<int> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => PeopleCompanion(id: id, name: name, createdAt: createdAt, rowid: rowid),
          createCompanionCallback: ({
            required String id,
            required String name,
            required int createdAt,
            Value<int> rowid = const Value.absent(),
          }) => PeopleCompanion.insert(id: id, name: name, createdAt: createdAt, rowid: rowid),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable<$PeopleTable, Person>(table), $$PeopleTableReferences(db, table, e))).toList(),
          prefetchHooksCallback: ({loansRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (loansRefs) db.loans],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (loansRefs)
                    await $_getPrefetchedDataByColumns<Person, $PeopleTable, Loan, $LoansTable>(
                      currentTable: table,
                      referencedTable: $$PeopleTableReferences._loansRefsTable(db),
                      managerFromTypedResult: (p0) => $$PeopleTableReferences(db, table, p0).loansRefs,
                      currentColumn: 'id',
                      referencedColumn: 'person_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$PeopleTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PeopleTable,
      Person,
      $$PeopleTableFilterComposer,
      $$PeopleTableOrderingComposer,
      $$PeopleTableAnnotationComposer,
      $$PeopleTableCreateCompanionBuilder,
      $$PeopleTableUpdateCompanionBuilder,
      (Person, $$PeopleTableReferences),
      Person,
      PrefetchHooks Function({bool loansRefs})
    >;
typedef $$LoansTableCreateCompanionBuilder = LoansCompanion Function({
  required String accountId,
  required String personId,
  Value<int> rowid,
});
typedef $$LoansTableUpdateCompanionBuilder = LoansCompanion Function({
  Value<String> accountId,
  Value<String> personId,
  Value<int> rowid,
});

final class $$LoansTableReferences extends BaseReferences<_$AppDatabase, $LoansTable, Loan> {
  $$LoansTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $AccountsTable _accountIdTable(_$AppDatabase db) => db.accounts.createAlias('loans__account_id__accounts__id');

  $$AccountsTableProcessedTableManager get accountId {
    final $_column = $_itemColumn<String>('account_id')!;

    final manager = $$AccountsTableTableManager($_db, $_db.accounts).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $PeopleTable _personIdTable(_$AppDatabase db) => db.people.createAlias('loans__person_id__people__id');

  $$PeopleTableProcessedTableManager get personId {
    final $_column = $_itemColumn<String>('person_id')!;

    final manager = $$PeopleTableTableManager($_db, $_db.people).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_personIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$LoansTableFilterComposer extends Composer<_$AppDatabase, $LoansTable> {
  $$LoansTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$AccountsTableFilterComposer get accountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PeopleTableFilterComposer get personId {
    final $$PeopleTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.personId,
      referencedTable: $db.people,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PeopleTableFilterComposer(
            $db: $db,
            $table: $db.people,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LoansTableOrderingComposer extends Composer<_$AppDatabase, $LoansTable> {
  $$LoansTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$AccountsTableOrderingComposer get accountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$AccountsTableOrderingComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PeopleTableOrderingComposer get personId {
    final $$PeopleTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.personId,
      referencedTable: $db.people,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PeopleTableOrderingComposer(
            $db: $db,
            $table: $db.people,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LoansTableAnnotationComposer extends Composer<_$AppDatabase, $LoansTable> {
  $$LoansTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$AccountsTableAnnotationComposer get accountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PeopleTableAnnotationComposer get personId {
    final $$PeopleTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.personId,
      referencedTable: $db.people,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PeopleTableAnnotationComposer(
            $db: $db,
            $table: $db.people,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LoansTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LoansTable,
          Loan,
          $$LoansTableFilterComposer,
          $$LoansTableOrderingComposer,
          $$LoansTableAnnotationComposer,
          $$LoansTableCreateCompanionBuilder,
          $$LoansTableUpdateCompanionBuilder,
          (Loan, $$LoansTableReferences),
          Loan,
          PrefetchHooks Function({bool accountId, bool personId})
        > {
  $$LoansTableTableManager(_$AppDatabase db, $LoansTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$LoansTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$LoansTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$LoansTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> accountId = const Value.absent(),
            Value<String> personId = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => LoansCompanion(accountId: accountId, personId: personId, rowid: rowid),
          createCompanionCallback: ({
            required String accountId,
            required String personId,
            Value<int> rowid = const Value.absent(),
          }) => LoansCompanion.insert(accountId: accountId, personId: personId, rowid: rowid),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable<$LoansTable, Loan>(table), $$LoansTableReferences(db, table, e))).toList(),
          prefetchHooksCallback: ({accountId = false, personId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (accountId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.accountId,
                        referencedTable: $$LoansTableReferences._accountIdTable(db),
                        referencedColumn: $$LoansTableReferences._accountIdTable(db).id,
                      ) as T;
                    }
                    if (personId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.personId,
                        referencedTable: $$LoansTableReferences._personIdTable(db),
                        referencedColumn: $$LoansTableReferences._personIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$LoansTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LoansTable,
      Loan,
      $$LoansTableFilterComposer,
      $$LoansTableOrderingComposer,
      $$LoansTableAnnotationComposer,
      $$LoansTableCreateCompanionBuilder,
      $$LoansTableUpdateCompanionBuilder,
      (Loan, $$LoansTableReferences),
      Loan,
      PrefetchHooks Function({bool accountId, bool personId})
    >;
typedef $$PostingsTableCreateCompanionBuilder = PostingsCompanion Function({
  required String id,
  required String transactionId,
  required String accountId,
  required int amountPaise,
  Value<int> rowid,
});
typedef $$PostingsTableUpdateCompanionBuilder = PostingsCompanion Function({
  Value<String> id,
  Value<String> transactionId,
  Value<String> accountId,
  Value<int> amountPaise,
  Value<int> rowid,
});

final class $$PostingsTableReferences extends BaseReferences<_$AppDatabase, $PostingsTable, Posting> {
  $$PostingsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $LedgerTransactionsTable _transactionIdTable(_$AppDatabase db) =>
      db.ledgerTransactions.createAlias('postings__transaction_id__ledger_transactions__id');

  $$LedgerTransactionsTableProcessedTableManager get transactionId {
    final $_column = $_itemColumn<String>('transaction_id')!;

    final manager = $$LedgerTransactionsTableTableManager(
      $_db,
      $_db.ledgerTransactions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_transactionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $AccountsTable _accountIdTable(_$AppDatabase db) =>
      db.accounts.createAlias('postings__account_id__accounts__id');

  $$AccountsTableProcessedTableManager get accountId {
    final $_column = $_itemColumn<String>('account_id')!;

    final manager = $$AccountsTableTableManager($_db, $_db.accounts).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$PostingsTableFilterComposer extends Composer<_$AppDatabase, $PostingsTable> {
  $$PostingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get amountPaise =>
      $composableBuilder(column: $table.amountPaise, builder: (column) => ColumnFilters(column));

  $$LedgerTransactionsTableFilterComposer get transactionId {
    final $$LedgerTransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.ledgerTransactions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LedgerTransactionsTableFilterComposer(
            $db: $db,
            $table: $db.ledgerTransactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AccountsTableFilterComposer get accountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PostingsTableOrderingComposer extends Composer<_$AppDatabase, $PostingsTable> {
  $$PostingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get amountPaise =>
      $composableBuilder(column: $table.amountPaise, builder: (column) => ColumnOrderings(column));

  $$LedgerTransactionsTableOrderingComposer get transactionId {
    final $$LedgerTransactionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.ledgerTransactions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LedgerTransactionsTableOrderingComposer(
            $db: $db,
            $table: $db.ledgerTransactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AccountsTableOrderingComposer get accountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$AccountsTableOrderingComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PostingsTableAnnotationComposer extends Composer<_$AppDatabase, $PostingsTable> {
  $$PostingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get amountPaise => $composableBuilder(column: $table.amountPaise, builder: (column) => column);

  $$LedgerTransactionsTableAnnotationComposer get transactionId {
    final $$LedgerTransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.ledgerTransactions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LedgerTransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.ledgerTransactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AccountsTableAnnotationComposer get accountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PostingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PostingsTable,
          Posting,
          $$PostingsTableFilterComposer,
          $$PostingsTableOrderingComposer,
          $$PostingsTableAnnotationComposer,
          $$PostingsTableCreateCompanionBuilder,
          $$PostingsTableUpdateCompanionBuilder,
          (Posting, $$PostingsTableReferences),
          Posting,
          PrefetchHooks Function({bool transactionId, bool accountId})
        > {
  $$PostingsTableTableManager(_$AppDatabase db, $PostingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$PostingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$PostingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$PostingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> transactionId = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<int> amountPaise = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PostingsCompanion(
                id: id,
                transactionId: transactionId,
                accountId: accountId,
                amountPaise: amountPaise,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String transactionId,
                required String accountId,
                required int amountPaise,
                Value<int> rowid = const Value.absent(),
              }) => PostingsCompanion.insert(
                id: id,
                transactionId: transactionId,
                accountId: accountId,
                amountPaise: amountPaise,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable<$PostingsTable, Posting>(table), $$PostingsTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: ({transactionId = false, accountId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (transactionId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.transactionId,
                        referencedTable: $$PostingsTableReferences._transactionIdTable(db),
                        referencedColumn: $$PostingsTableReferences._transactionIdTable(db).id,
                      ) as T;
                    }
                    if (accountId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.accountId,
                        referencedTable: $$PostingsTableReferences._accountIdTable(db),
                        referencedColumn: $$PostingsTableReferences._accountIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$PostingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PostingsTable,
      Posting,
      $$PostingsTableFilterComposer,
      $$PostingsTableOrderingComposer,
      $$PostingsTableAnnotationComposer,
      $$PostingsTableCreateCompanionBuilder,
      $$PostingsTableUpdateCompanionBuilder,
      (Posting, $$PostingsTableReferences),
      Posting,
      PrefetchHooks Function({bool transactionId, bool accountId})
    >;
typedef $$TransactionRevisionsTableCreateCompanionBuilder = TransactionRevisionsCompanion Function({
  Value<int> id,
  required String transactionId,
  required int revision,
  required String action,
  required String snapshotJson,
  Value<String?> reason,
  Value<String?> operationId,
  required int changedAt,
});
typedef $$TransactionRevisionsTableUpdateCompanionBuilder = TransactionRevisionsCompanion Function({
  Value<int> id,
  Value<String> transactionId,
  Value<int> revision,
  Value<String> action,
  Value<String> snapshotJson,
  Value<String?> reason,
  Value<String?> operationId,
  Value<int> changedAt,
});

final class $$TransactionRevisionsTableReferences
    extends BaseReferences<_$AppDatabase, $TransactionRevisionsTable, TransactionRevision> {
  $$TransactionRevisionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $LedgerTransactionsTable _transactionIdTable(_$AppDatabase db) =>
      db.ledgerTransactions.createAlias('transaction_revisions__transaction_id__ledger_transactions__id');

  $$LedgerTransactionsTableProcessedTableManager get transactionId {
    final $_column = $_itemColumn<String>('transaction_id')!;

    final manager = $$LedgerTransactionsTableTableManager(
      $_db,
      $_db.ledgerTransactions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_transactionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$TransactionRevisionsTableFilterComposer extends Composer<_$AppDatabase, $TransactionRevisionsTable> {
  $$TransactionRevisionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get action =>
      $composableBuilder(column: $table.action, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get snapshotJson =>
      $composableBuilder(column: $table.snapshotJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get operationId =>
      $composableBuilder(column: $table.operationId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get changedAt =>
      $composableBuilder(column: $table.changedAt, builder: (column) => ColumnFilters(column));

  $$LedgerTransactionsTableFilterComposer get transactionId {
    final $$LedgerTransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.ledgerTransactions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LedgerTransactionsTableFilterComposer(
            $db: $db,
            $table: $db.ledgerTransactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionRevisionsTableOrderingComposer extends Composer<_$AppDatabase, $TransactionRevisionsTable> {
  $$TransactionRevisionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get action =>
      $composableBuilder(column: $table.action, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get snapshotJson =>
      $composableBuilder(column: $table.snapshotJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get operationId =>
      $composableBuilder(column: $table.operationId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get changedAt =>
      $composableBuilder(column: $table.changedAt, builder: (column) => ColumnOrderings(column));

  $$LedgerTransactionsTableOrderingComposer get transactionId {
    final $$LedgerTransactionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.ledgerTransactions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LedgerTransactionsTableOrderingComposer(
            $db: $db,
            $table: $db.ledgerTransactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionRevisionsTableAnnotationComposer extends Composer<_$AppDatabase, $TransactionRevisionsTable> {
  $$TransactionRevisionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get revision => $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<String> get action => $composableBuilder(column: $table.action, builder: (column) => column);

  GeneratedColumn<String> get snapshotJson =>
      $composableBuilder(column: $table.snapshotJson, builder: (column) => column);

  GeneratedColumn<String> get reason => $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumn<String> get operationId =>
      $composableBuilder(column: $table.operationId, builder: (column) => column);

  GeneratedColumn<int> get changedAt => $composableBuilder(column: $table.changedAt, builder: (column) => column);

  $$LedgerTransactionsTableAnnotationComposer get transactionId {
    final $$LedgerTransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.ledgerTransactions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LedgerTransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.ledgerTransactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionRevisionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TransactionRevisionsTable,
          TransactionRevision,
          $$TransactionRevisionsTableFilterComposer,
          $$TransactionRevisionsTableOrderingComposer,
          $$TransactionRevisionsTableAnnotationComposer,
          $$TransactionRevisionsTableCreateCompanionBuilder,
          $$TransactionRevisionsTableUpdateCompanionBuilder,
          (TransactionRevision, $$TransactionRevisionsTableReferences),
          TransactionRevision,
          PrefetchHooks Function({bool transactionId})
        > {
  $$TransactionRevisionsTableTableManager(_$AppDatabase db, $TransactionRevisionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$TransactionRevisionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$TransactionRevisionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$TransactionRevisionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> transactionId = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<String> action = const Value.absent(),
                Value<String> snapshotJson = const Value.absent(),
                Value<String?> reason = const Value.absent(),
                Value<String?> operationId = const Value.absent(),
                Value<int> changedAt = const Value.absent(),
              }) => TransactionRevisionsCompanion(
                id: id,
                transactionId: transactionId,
                revision: revision,
                action: action,
                snapshotJson: snapshotJson,
                reason: reason,
                operationId: operationId,
                changedAt: changedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String transactionId,
                required int revision,
                required String action,
                required String snapshotJson,
                Value<String?> reason = const Value.absent(),
                Value<String?> operationId = const Value.absent(),
                required int changedAt,
              }) => TransactionRevisionsCompanion.insert(
                id: id,
                transactionId: transactionId,
                revision: revision,
                action: action,
                snapshotJson: snapshotJson,
                reason: reason,
                operationId: operationId,
                changedAt: changedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TransactionRevisionsTable, TransactionRevision>(table),
                  $$TransactionRevisionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({transactionId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (transactionId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.transactionId,
                        referencedTable: $$TransactionRevisionsTableReferences._transactionIdTable(db),
                        referencedColumn: $$TransactionRevisionsTableReferences._transactionIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$TransactionRevisionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TransactionRevisionsTable,
      TransactionRevision,
      $$TransactionRevisionsTableFilterComposer,
      $$TransactionRevisionsTableOrderingComposer,
      $$TransactionRevisionsTableAnnotationComposer,
      $$TransactionRevisionsTableCreateCompanionBuilder,
      $$TransactionRevisionsTableUpdateCompanionBuilder,
      (TransactionRevision, $$TransactionRevisionsTableReferences),
      TransactionRevision,
      PrefetchHooks Function({bool transactionId})
    >;
typedef $$BalanceCheckpointsTableCreateCompanionBuilder = BalanceCheckpointsCompanion Function({
  required String id,
  required String accountId,
  required int asOf,
  required int actualPaise,
  required String source,
  Value<String?> note,
  Value<bool> needsRecheck,
  required int createdAt,
  Value<int?> deletedAt,
  Value<int> rowid,
});
typedef $$BalanceCheckpointsTableUpdateCompanionBuilder = BalanceCheckpointsCompanion Function({
  Value<String> id,
  Value<String> accountId,
  Value<int> asOf,
  Value<int> actualPaise,
  Value<String> source,
  Value<String?> note,
  Value<bool> needsRecheck,
  Value<int> createdAt,
  Value<int?> deletedAt,
  Value<int> rowid,
});

final class $$BalanceCheckpointsTableReferences
    extends BaseReferences<_$AppDatabase, $BalanceCheckpointsTable, BalanceCheckpoint> {
  $$BalanceCheckpointsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $AccountsTable _accountIdTable(_$AppDatabase db) =>
      db.accounts.createAlias('balance_checkpoints__account_id__accounts__id');

  $$AccountsTableProcessedTableManager get accountId {
    final $_column = $_itemColumn<String>('account_id')!;

    final manager = $$AccountsTableTableManager($_db, $_db.accounts).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$BalanceCheckpointsTableFilterComposer extends Composer<_$AppDatabase, $BalanceCheckpointsTable> {
  $$BalanceCheckpointsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get asOf => $composableBuilder(column: $table.asOf, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get actualPaise =>
      $composableBuilder(column: $table.actualPaise, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get note => $composableBuilder(column: $table.note, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get needsRecheck =>
      $composableBuilder(column: $table.needsRecheck, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  $$AccountsTableFilterComposer get accountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BalanceCheckpointsTableOrderingComposer extends Composer<_$AppDatabase, $BalanceCheckpointsTable> {
  $$BalanceCheckpointsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get asOf =>
      $composableBuilder(column: $table.asOf, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get actualPaise =>
      $composableBuilder(column: $table.actualPaise, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get needsRecheck =>
      $composableBuilder(column: $table.needsRecheck, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  $$AccountsTableOrderingComposer get accountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$AccountsTableOrderingComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BalanceCheckpointsTableAnnotationComposer extends Composer<_$AppDatabase, $BalanceCheckpointsTable> {
  $$BalanceCheckpointsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get asOf => $composableBuilder(column: $table.asOf, builder: (column) => column);

  GeneratedColumn<int> get actualPaise => $composableBuilder(column: $table.actualPaise, builder: (column) => column);

  GeneratedColumn<String> get source => $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get note => $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<bool> get needsRecheck =>
      $composableBuilder(column: $table.needsRecheck, builder: (column) => column);

  GeneratedColumn<int> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get deletedAt => $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  $$AccountsTableAnnotationComposer get accountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BalanceCheckpointsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BalanceCheckpointsTable,
          BalanceCheckpoint,
          $$BalanceCheckpointsTableFilterComposer,
          $$BalanceCheckpointsTableOrderingComposer,
          $$BalanceCheckpointsTableAnnotationComposer,
          $$BalanceCheckpointsTableCreateCompanionBuilder,
          $$BalanceCheckpointsTableUpdateCompanionBuilder,
          (BalanceCheckpoint, $$BalanceCheckpointsTableReferences),
          BalanceCheckpoint,
          PrefetchHooks Function({bool accountId})
        > {
  $$BalanceCheckpointsTableTableManager(_$AppDatabase db, $BalanceCheckpointsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$BalanceCheckpointsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$BalanceCheckpointsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$BalanceCheckpointsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<int> asOf = const Value.absent(),
                Value<int> actualPaise = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<bool> needsRecheck = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BalanceCheckpointsCompanion(
                id: id,
                accountId: accountId,
                asOf: asOf,
                actualPaise: actualPaise,
                source: source,
                note: note,
                needsRecheck: needsRecheck,
                createdAt: createdAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String accountId,
                required int asOf,
                required int actualPaise,
                required String source,
                Value<String?> note = const Value.absent(),
                Value<bool> needsRecheck = const Value.absent(),
                required int createdAt,
                Value<int?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BalanceCheckpointsCompanion.insert(
                id: id,
                accountId: accountId,
                asOf: asOf,
                actualPaise: actualPaise,
                source: source,
                note: note,
                needsRecheck: needsRecheck,
                createdAt: createdAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BalanceCheckpointsTable, BalanceCheckpoint>(table),
                  $$BalanceCheckpointsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({accountId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (accountId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.accountId,
                        referencedTable: $$BalanceCheckpointsTableReferences._accountIdTable(db),
                        referencedColumn: $$BalanceCheckpointsTableReferences._accountIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$BalanceCheckpointsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BalanceCheckpointsTable,
      BalanceCheckpoint,
      $$BalanceCheckpointsTableFilterComposer,
      $$BalanceCheckpointsTableOrderingComposer,
      $$BalanceCheckpointsTableAnnotationComposer,
      $$BalanceCheckpointsTableCreateCompanionBuilder,
      $$BalanceCheckpointsTableUpdateCompanionBuilder,
      (BalanceCheckpoint, $$BalanceCheckpointsTableReferences),
      BalanceCheckpoint,
      PrefetchHooks Function({bool accountId})
    >;
typedef $$BackupConfigsTableCreateCompanionBuilder = BackupConfigsCompanion Function({
  Value<int> id,
  required String folderUri,
  required String folderName,
  required int setUpAt,
});
typedef $$BackupConfigsTableUpdateCompanionBuilder = BackupConfigsCompanion Function({
  Value<int> id,
  Value<String> folderUri,
  Value<String> folderName,
  Value<int> setUpAt,
});

class $$BackupConfigsTableFilterComposer extends Composer<_$AppDatabase, $BackupConfigsTable> {
  $$BackupConfigsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get folderUri =>
      $composableBuilder(column: $table.folderUri, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get folderName =>
      $composableBuilder(column: $table.folderName, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get setUpAt =>
      $composableBuilder(column: $table.setUpAt, builder: (column) => ColumnFilters(column));
}

class $$BackupConfigsTableOrderingComposer extends Composer<_$AppDatabase, $BackupConfigsTable> {
  $$BackupConfigsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get folderUri =>
      $composableBuilder(column: $table.folderUri, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get folderName =>
      $composableBuilder(column: $table.folderName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get setUpAt =>
      $composableBuilder(column: $table.setUpAt, builder: (column) => ColumnOrderings(column));
}

class $$BackupConfigsTableAnnotationComposer extends Composer<_$AppDatabase, $BackupConfigsTable> {
  $$BackupConfigsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get folderUri => $composableBuilder(column: $table.folderUri, builder: (column) => column);

  GeneratedColumn<String> get folderName => $composableBuilder(column: $table.folderName, builder: (column) => column);

  GeneratedColumn<int> get setUpAt => $composableBuilder(column: $table.setUpAt, builder: (column) => column);
}

class $$BackupConfigsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BackupConfigsTable,
          BackupConfig,
          $$BackupConfigsTableFilterComposer,
          $$BackupConfigsTableOrderingComposer,
          $$BackupConfigsTableAnnotationComposer,
          $$BackupConfigsTableCreateCompanionBuilder,
          $$BackupConfigsTableUpdateCompanionBuilder,
          (BackupConfig, BaseReferences<_$AppDatabase, $BackupConfigsTable, BackupConfig>),
          BackupConfig,
          PrefetchHooks Function()
        > {
  $$BackupConfigsTableTableManager(_$AppDatabase db, $BackupConfigsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$BackupConfigsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$BackupConfigsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$BackupConfigsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> folderUri = const Value.absent(),
            Value<String> folderName = const Value.absent(),
            Value<int> setUpAt = const Value.absent(),
          }) => BackupConfigsCompanion(id: id, folderUri: folderUri, folderName: folderName, setUpAt: setUpAt),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String folderUri,
            required String folderName,
            required int setUpAt,
          }) => BackupConfigsCompanion.insert(id: id, folderUri: folderUri, folderName: folderName, setUpAt: setUpAt),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BackupConfigsTable, BackupConfig>(table),
                  BaseReferences<_$AppDatabase, $BackupConfigsTable, BackupConfig>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BackupConfigsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BackupConfigsTable,
      BackupConfig,
      $$BackupConfigsTableFilterComposer,
      $$BackupConfigsTableOrderingComposer,
      $$BackupConfigsTableAnnotationComposer,
      $$BackupConfigsTableCreateCompanionBuilder,
      $$BackupConfigsTableUpdateCompanionBuilder,
      (BackupConfig, BaseReferences<_$AppDatabase, $BackupConfigsTable, BackupConfig>),
      BackupConfig,
      PrefetchHooks Function()
    >;
typedef $$BackupRunsTableCreateCompanionBuilder = BackupRunsCompanion Function({
  required String id,
  required String folderUri,
  required int startedAt,
  required String status,
  Value<String> files,
  Value<int> totalBytes,
  Value<int?> finishedAt,
  Value<int> rowid,
});
typedef $$BackupRunsTableUpdateCompanionBuilder = BackupRunsCompanion Function({
  Value<String> id,
  Value<String> folderUri,
  Value<int> startedAt,
  Value<String> status,
  Value<String> files,
  Value<int> totalBytes,
  Value<int?> finishedAt,
  Value<int> rowid,
});

class $$BackupRunsTableFilterComposer extends Composer<_$AppDatabase, $BackupRunsTable> {
  $$BackupRunsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get folderUri =>
      $composableBuilder(column: $table.folderUri, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get files =>
      $composableBuilder(column: $table.files, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get totalBytes =>
      $composableBuilder(column: $table.totalBytes, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get finishedAt =>
      $composableBuilder(column: $table.finishedAt, builder: (column) => ColumnFilters(column));
}

class $$BackupRunsTableOrderingComposer extends Composer<_$AppDatabase, $BackupRunsTable> {
  $$BackupRunsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get folderUri =>
      $composableBuilder(column: $table.folderUri, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get files =>
      $composableBuilder(column: $table.files, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get totalBytes =>
      $composableBuilder(column: $table.totalBytes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get finishedAt =>
      $composableBuilder(column: $table.finishedAt, builder: (column) => ColumnOrderings(column));
}

class $$BackupRunsTableAnnotationComposer extends Composer<_$AppDatabase, $BackupRunsTable> {
  $$BackupRunsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get folderUri => $composableBuilder(column: $table.folderUri, builder: (column) => column);

  GeneratedColumn<int> get startedAt => $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<String> get status => $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get files => $composableBuilder(column: $table.files, builder: (column) => column);

  GeneratedColumn<int> get totalBytes => $composableBuilder(column: $table.totalBytes, builder: (column) => column);

  GeneratedColumn<int> get finishedAt => $composableBuilder(column: $table.finishedAt, builder: (column) => column);
}

class $$BackupRunsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BackupRunsTable,
          BackupRun,
          $$BackupRunsTableFilterComposer,
          $$BackupRunsTableOrderingComposer,
          $$BackupRunsTableAnnotationComposer,
          $$BackupRunsTableCreateCompanionBuilder,
          $$BackupRunsTableUpdateCompanionBuilder,
          (BackupRun, BaseReferences<_$AppDatabase, $BackupRunsTable, BackupRun>),
          BackupRun,
          PrefetchHooks Function()
        > {
  $$BackupRunsTableTableManager(_$AppDatabase db, $BackupRunsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$BackupRunsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$BackupRunsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$BackupRunsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> folderUri = const Value.absent(),
                Value<int> startedAt = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> files = const Value.absent(),
                Value<int> totalBytes = const Value.absent(),
                Value<int?> finishedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BackupRunsCompanion(
                id: id,
                folderUri: folderUri,
                startedAt: startedAt,
                status: status,
                files: files,
                totalBytes: totalBytes,
                finishedAt: finishedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String folderUri,
                required int startedAt,
                required String status,
                Value<String> files = const Value.absent(),
                Value<int> totalBytes = const Value.absent(),
                Value<int?> finishedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BackupRunsCompanion.insert(
                id: id,
                folderUri: folderUri,
                startedAt: startedAt,
                status: status,
                files: files,
                totalBytes: totalBytes,
                finishedAt: finishedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BackupRunsTable, BackupRun>(table),
                  BaseReferences<_$AppDatabase, $BackupRunsTable, BackupRun>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BackupRunsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BackupRunsTable,
      BackupRun,
      $$BackupRunsTableFilterComposer,
      $$BackupRunsTableOrderingComposer,
      $$BackupRunsTableAnnotationComposer,
      $$BackupRunsTableCreateCompanionBuilder,
      $$BackupRunsTableUpdateCompanionBuilder,
      (BackupRun, BaseReferences<_$AppDatabase, $BackupRunsTable, BackupRun>),
      BackupRun,
      PrefetchHooks Function()
    >;
typedef $$CaptureDraftsTableCreateCompanionBuilder = CaptureDraftsCompanion Function({
  required String id,
  required String identity,
  required String source,
  Value<String?> senderCode,
  Value<String?> body,
  required int receivedAt,
  required int occurredAt,
  required String kind,
  required int amountPaise,
  Value<String?> method,
  Value<String?> channel,
  Value<String?> last4,
  Value<String?> payee,
  Value<bool> toPerson,
  Value<String?> reference,
  Value<String?> accountId,
  Value<String?> categoryId,
  required String status,
  required String transactionId,
  Value<String?> batch,
  Value<String?> settledWith,
  Value<int?> lentAt,
  Value<String?> ownTransferTo,
  required int createdAt,
  required int updatedAt,
  Value<int> rowid,
});
typedef $$CaptureDraftsTableUpdateCompanionBuilder = CaptureDraftsCompanion Function({
  Value<String> id,
  Value<String> identity,
  Value<String> source,
  Value<String?> senderCode,
  Value<String?> body,
  Value<int> receivedAt,
  Value<int> occurredAt,
  Value<String> kind,
  Value<int> amountPaise,
  Value<String?> method,
  Value<String?> channel,
  Value<String?> last4,
  Value<String?> payee,
  Value<bool> toPerson,
  Value<String?> reference,
  Value<String?> accountId,
  Value<String?> categoryId,
  Value<String> status,
  Value<String> transactionId,
  Value<String?> batch,
  Value<String?> settledWith,
  Value<int?> lentAt,
  Value<String?> ownTransferTo,
  Value<int> createdAt,
  Value<int> updatedAt,
  Value<int> rowid,
});

final class $$CaptureDraftsTableReferences extends BaseReferences<_$AppDatabase, $CaptureDraftsTable, CaptureDraft> {
  $$CaptureDraftsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$TransactionSourcesTable, List<TransactionSource>> _transactionSourcesRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.transactionSources,
    aliasName: 'capture_drafts__id__transaction_sources__draft_id',
  );

  $$TransactionSourcesTableProcessedTableManager get transactionSourcesRefs {
    final manager = $$TransactionSourcesTableTableManager(
      $_db,
      $_db.transactionSources,
    ).filter((f) => f.draftId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_transactionSourcesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$SplitPairsTable, List<SplitPair>> _splitAsOutTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.splitPairs, aliasName: 'capture_drafts__id__split_pairs__out_id');

  $$SplitPairsTableProcessedTableManager get splitAsOut {
    final manager = $$SplitPairsTableTableManager(
      $_db,
      $_db.splitPairs,
    ).filter((f) => f.outId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_splitAsOutTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$SplitPairsTable, List<SplitPair>> _splitAsIntoTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.splitPairs, aliasName: 'capture_drafts__id__split_pairs__into_id');

  $$SplitPairsTableProcessedTableManager get splitAsInto {
    final manager = $$SplitPairsTableTableManager(
      $_db,
      $_db.splitPairs,
    ).filter((f) => f.intoId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_splitAsIntoTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$CaptureDraftsTableFilterComposer extends Composer<_$AppDatabase, $CaptureDraftsTable> {
  $$CaptureDraftsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get identity =>
      $composableBuilder(column: $table.identity, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get senderCode =>
      $composableBuilder(column: $table.senderCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get body => $composableBuilder(column: $table.body, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get receivedAt =>
      $composableBuilder(column: $table.receivedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get occurredAt =>
      $composableBuilder(column: $table.occurredAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get amountPaise =>
      $composableBuilder(column: $table.amountPaise, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get method =>
      $composableBuilder(column: $table.method, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get channel =>
      $composableBuilder(column: $table.channel, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get last4 =>
      $composableBuilder(column: $table.last4, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get payee =>
      $composableBuilder(column: $table.payee, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get toPerson =>
      $composableBuilder(column: $table.toPerson, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get reference =>
      $composableBuilder(column: $table.reference, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get categoryId =>
      $composableBuilder(column: $table.categoryId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get transactionId =>
      $composableBuilder(column: $table.transactionId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get batch =>
      $composableBuilder(column: $table.batch, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get settledWith =>
      $composableBuilder(column: $table.settledWith, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get lentAt =>
      $composableBuilder(column: $table.lentAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get ownTransferTo =>
      $composableBuilder(column: $table.ownTransferTo, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  Expression<bool> transactionSourcesRefs(Expression<bool> Function($$TransactionSourcesTableFilterComposer f) f) {
    final $$TransactionSourcesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactionSources,
      getReferencedColumn: (t) => t.draftId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TransactionSourcesTableFilterComposer(
            $db: $db,
            $table: $db.transactionSources,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> splitAsOut(Expression<bool> Function($$SplitPairsTableFilterComposer f) f) {
    final $$SplitPairsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.splitPairs,
      getReferencedColumn: (t) => t.outId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SplitPairsTableFilterComposer(
            $db: $db,
            $table: $db.splitPairs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> splitAsInto(Expression<bool> Function($$SplitPairsTableFilterComposer f) f) {
    final $$SplitPairsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.splitPairs,
      getReferencedColumn: (t) => t.intoId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SplitPairsTableFilterComposer(
            $db: $db,
            $table: $db.splitPairs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CaptureDraftsTableOrderingComposer extends Composer<_$AppDatabase, $CaptureDraftsTable> {
  $$CaptureDraftsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get identity =>
      $composableBuilder(column: $table.identity, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get senderCode =>
      $composableBuilder(column: $table.senderCode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get receivedAt =>
      $composableBuilder(column: $table.receivedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get occurredAt =>
      $composableBuilder(column: $table.occurredAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get amountPaise =>
      $composableBuilder(column: $table.amountPaise, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get method =>
      $composableBuilder(column: $table.method, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get channel =>
      $composableBuilder(column: $table.channel, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get last4 =>
      $composableBuilder(column: $table.last4, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get payee =>
      $composableBuilder(column: $table.payee, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get toPerson =>
      $composableBuilder(column: $table.toPerson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get reference =>
      $composableBuilder(column: $table.reference, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get categoryId =>
      $composableBuilder(column: $table.categoryId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get transactionId =>
      $composableBuilder(column: $table.transactionId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get batch =>
      $composableBuilder(column: $table.batch, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get settledWith =>
      $composableBuilder(column: $table.settledWith, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get lentAt =>
      $composableBuilder(column: $table.lentAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get ownTransferTo =>
      $composableBuilder(column: $table.ownTransferTo, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$CaptureDraftsTableAnnotationComposer extends Composer<_$AppDatabase, $CaptureDraftsTable> {
  $$CaptureDraftsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get identity => $composableBuilder(column: $table.identity, builder: (column) => column);

  GeneratedColumn<String> get source => $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get senderCode => $composableBuilder(column: $table.senderCode, builder: (column) => column);

  GeneratedColumn<String> get body => $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<int> get receivedAt => $composableBuilder(column: $table.receivedAt, builder: (column) => column);

  GeneratedColumn<int> get occurredAt => $composableBuilder(column: $table.occurredAt, builder: (column) => column);

  GeneratedColumn<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get amountPaise => $composableBuilder(column: $table.amountPaise, builder: (column) => column);

  GeneratedColumn<String> get method => $composableBuilder(column: $table.method, builder: (column) => column);

  GeneratedColumn<String> get channel => $composableBuilder(column: $table.channel, builder: (column) => column);

  GeneratedColumn<String> get last4 => $composableBuilder(column: $table.last4, builder: (column) => column);

  GeneratedColumn<String> get payee => $composableBuilder(column: $table.payee, builder: (column) => column);

  GeneratedColumn<bool> get toPerson => $composableBuilder(column: $table.toPerson, builder: (column) => column);

  GeneratedColumn<String> get reference => $composableBuilder(column: $table.reference, builder: (column) => column);

  GeneratedColumn<String> get accountId => $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(column: $table.categoryId, builder: (column) => column);

  GeneratedColumn<String> get status => $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get transactionId =>
      $composableBuilder(column: $table.transactionId, builder: (column) => column);

  GeneratedColumn<String> get batch => $composableBuilder(column: $table.batch, builder: (column) => column);

  GeneratedColumn<String> get settledWith =>
      $composableBuilder(column: $table.settledWith, builder: (column) => column);

  GeneratedColumn<int> get lentAt => $composableBuilder(column: $table.lentAt, builder: (column) => column);

  GeneratedColumn<String> get ownTransferTo =>
      $composableBuilder(column: $table.ownTransferTo, builder: (column) => column);

  GeneratedColumn<int> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt => $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> transactionSourcesRefs<T extends Object>(
    Expression<T> Function($$TransactionSourcesTableAnnotationComposer a) f,
  ) {
    final $$TransactionSourcesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactionSources,
      getReferencedColumn: (t) => t.draftId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TransactionSourcesTableAnnotationComposer(
            $db: $db,
            $table: $db.transactionSources,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> splitAsOut<T extends Object>(Expression<T> Function($$SplitPairsTableAnnotationComposer a) f) {
    final $$SplitPairsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.splitPairs,
      getReferencedColumn: (t) => t.outId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SplitPairsTableAnnotationComposer(
            $db: $db,
            $table: $db.splitPairs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> splitAsInto<T extends Object>(Expression<T> Function($$SplitPairsTableAnnotationComposer a) f) {
    final $$SplitPairsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.splitPairs,
      getReferencedColumn: (t) => t.intoId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SplitPairsTableAnnotationComposer(
            $db: $db,
            $table: $db.splitPairs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CaptureDraftsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CaptureDraftsTable,
          CaptureDraft,
          $$CaptureDraftsTableFilterComposer,
          $$CaptureDraftsTableOrderingComposer,
          $$CaptureDraftsTableAnnotationComposer,
          $$CaptureDraftsTableCreateCompanionBuilder,
          $$CaptureDraftsTableUpdateCompanionBuilder,
          (CaptureDraft, $$CaptureDraftsTableReferences),
          CaptureDraft,
          PrefetchHooks Function({bool transactionSourcesRefs, bool splitAsOut, bool splitAsInto})
        > {
  $$CaptureDraftsTableTableManager(_$AppDatabase db, $CaptureDraftsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$CaptureDraftsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$CaptureDraftsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$CaptureDraftsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> identity = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String?> senderCode = const Value.absent(),
                Value<String?> body = const Value.absent(),
                Value<int> receivedAt = const Value.absent(),
                Value<int> occurredAt = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<int> amountPaise = const Value.absent(),
                Value<String?> method = const Value.absent(),
                Value<String?> channel = const Value.absent(),
                Value<String?> last4 = const Value.absent(),
                Value<String?> payee = const Value.absent(),
                Value<bool> toPerson = const Value.absent(),
                Value<String?> reference = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> transactionId = const Value.absent(),
                Value<String?> batch = const Value.absent(),
                Value<String?> settledWith = const Value.absent(),
                Value<int?> lentAt = const Value.absent(),
                Value<String?> ownTransferTo = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CaptureDraftsCompanion(
                id: id,
                identity: identity,
                source: source,
                senderCode: senderCode,
                body: body,
                receivedAt: receivedAt,
                occurredAt: occurredAt,
                kind: kind,
                amountPaise: amountPaise,
                method: method,
                channel: channel,
                last4: last4,
                payee: payee,
                toPerson: toPerson,
                reference: reference,
                accountId: accountId,
                categoryId: categoryId,
                status: status,
                transactionId: transactionId,
                batch: batch,
                settledWith: settledWith,
                lentAt: lentAt,
                ownTransferTo: ownTransferTo,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String identity,
                required String source,
                Value<String?> senderCode = const Value.absent(),
                Value<String?> body = const Value.absent(),
                required int receivedAt,
                required int occurredAt,
                required String kind,
                required int amountPaise,
                Value<String?> method = const Value.absent(),
                Value<String?> channel = const Value.absent(),
                Value<String?> last4 = const Value.absent(),
                Value<String?> payee = const Value.absent(),
                Value<bool> toPerson = const Value.absent(),
                Value<String?> reference = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                required String status,
                required String transactionId,
                Value<String?> batch = const Value.absent(),
                Value<String?> settledWith = const Value.absent(),
                Value<int?> lentAt = const Value.absent(),
                Value<String?> ownTransferTo = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => CaptureDraftsCompanion.insert(
                id: id,
                identity: identity,
                source: source,
                senderCode: senderCode,
                body: body,
                receivedAt: receivedAt,
                occurredAt: occurredAt,
                kind: kind,
                amountPaise: amountPaise,
                method: method,
                channel: channel,
                last4: last4,
                payee: payee,
                toPerson: toPerson,
                reference: reference,
                accountId: accountId,
                categoryId: categoryId,
                status: status,
                transactionId: transactionId,
                batch: batch,
                settledWith: settledWith,
                lentAt: lentAt,
                ownTransferTo: ownTransferTo,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CaptureDraftsTable, CaptureDraft>(table),
                  $$CaptureDraftsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({transactionSourcesRefs = false, splitAsOut = false, splitAsInto = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (transactionSourcesRefs) db.transactionSources,
                if (splitAsOut) db.splitPairs,
                if (splitAsInto) db.splitPairs,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (transactionSourcesRefs)
                    await $_getPrefetchedDataByColumns<
                      CaptureDraft,
                      $CaptureDraftsTable,
                      TransactionSource,
                      $TransactionSourcesTable
                    >(
                      currentTable: table,
                      referencedTable: $$CaptureDraftsTableReferences._transactionSourcesRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$CaptureDraftsTableReferences(db, table, p0).transactionSourcesRefs,
                      currentColumn: 'id',
                      referencedColumn: 'draft_id',
                      typedResults: items,
                    ),
                  if (splitAsOut)
                    await $_getPrefetchedDataByColumns<CaptureDraft, $CaptureDraftsTable, SplitPair, $SplitPairsTable>(
                      currentTable: table,
                      referencedTable: $$CaptureDraftsTableReferences._splitAsOutTable(db),
                      managerFromTypedResult: (p0) => $$CaptureDraftsTableReferences(db, table, p0).splitAsOut,
                      currentColumn: 'id',
                      referencedColumn: 'out_id',
                      typedResults: items,
                    ),
                  if (splitAsInto)
                    await $_getPrefetchedDataByColumns<CaptureDraft, $CaptureDraftsTable, SplitPair, $SplitPairsTable>(
                      currentTable: table,
                      referencedTable: $$CaptureDraftsTableReferences._splitAsIntoTable(db),
                      managerFromTypedResult: (p0) => $$CaptureDraftsTableReferences(db, table, p0).splitAsInto,
                      currentColumn: 'id',
                      referencedColumn: 'into_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$CaptureDraftsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CaptureDraftsTable,
      CaptureDraft,
      $$CaptureDraftsTableFilterComposer,
      $$CaptureDraftsTableOrderingComposer,
      $$CaptureDraftsTableAnnotationComposer,
      $$CaptureDraftsTableCreateCompanionBuilder,
      $$CaptureDraftsTableUpdateCompanionBuilder,
      (CaptureDraft, $$CaptureDraftsTableReferences),
      CaptureDraft,
      PrefetchHooks Function({bool transactionSourcesRefs, bool splitAsOut, bool splitAsInto})
    >;
typedef $$TransactionSourcesTableCreateCompanionBuilder = TransactionSourcesCompanion Function({
  required String draftId,
  required String transactionId,
  required String role,
  required int createdAt,
  Value<int> rowid,
});
typedef $$TransactionSourcesTableUpdateCompanionBuilder = TransactionSourcesCompanion Function({
  Value<String> draftId,
  Value<String> transactionId,
  Value<String> role,
  Value<int> createdAt,
  Value<int> rowid,
});

final class $$TransactionSourcesTableReferences
    extends BaseReferences<_$AppDatabase, $TransactionSourcesTable, TransactionSource> {
  $$TransactionSourcesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CaptureDraftsTable _draftIdTable(_$AppDatabase db) =>
      db.captureDrafts.createAlias('transaction_sources__draft_id__capture_drafts__id');

  $$CaptureDraftsTableProcessedTableManager get draftId {
    final $_column = $_itemColumn<String>('draft_id')!;

    final manager = $$CaptureDraftsTableTableManager($_db, $_db.captureDrafts).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_draftIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$TransactionSourcesTableFilterComposer extends Composer<_$AppDatabase, $TransactionSourcesTable> {
  $$TransactionSourcesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get transactionId =>
      $composableBuilder(column: $table.transactionId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get role => $composableBuilder(column: $table.role, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  $$CaptureDraftsTableFilterComposer get draftId {
    final $$CaptureDraftsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.draftId,
      referencedTable: $db.captureDrafts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CaptureDraftsTableFilterComposer(
            $db: $db,
            $table: $db.captureDrafts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionSourcesTableOrderingComposer extends Composer<_$AppDatabase, $TransactionSourcesTable> {
  $$TransactionSourcesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get transactionId =>
      $composableBuilder(column: $table.transactionId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  $$CaptureDraftsTableOrderingComposer get draftId {
    final $$CaptureDraftsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.draftId,
      referencedTable: $db.captureDrafts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CaptureDraftsTableOrderingComposer(
            $db: $db,
            $table: $db.captureDrafts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionSourcesTableAnnotationComposer extends Composer<_$AppDatabase, $TransactionSourcesTable> {
  $$TransactionSourcesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get transactionId =>
      $composableBuilder(column: $table.transactionId, builder: (column) => column);

  GeneratedColumn<String> get role => $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<int> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$CaptureDraftsTableAnnotationComposer get draftId {
    final $$CaptureDraftsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.draftId,
      referencedTable: $db.captureDrafts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CaptureDraftsTableAnnotationComposer(
            $db: $db,
            $table: $db.captureDrafts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionSourcesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TransactionSourcesTable,
          TransactionSource,
          $$TransactionSourcesTableFilterComposer,
          $$TransactionSourcesTableOrderingComposer,
          $$TransactionSourcesTableAnnotationComposer,
          $$TransactionSourcesTableCreateCompanionBuilder,
          $$TransactionSourcesTableUpdateCompanionBuilder,
          (TransactionSource, $$TransactionSourcesTableReferences),
          TransactionSource,
          PrefetchHooks Function({bool draftId})
        > {
  $$TransactionSourcesTableTableManager(_$AppDatabase db, $TransactionSourcesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$TransactionSourcesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$TransactionSourcesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$TransactionSourcesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> draftId = const Value.absent(),
                Value<String> transactionId = const Value.absent(),
                Value<String> role = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransactionSourcesCompanion(
                draftId: draftId,
                transactionId: transactionId,
                role: role,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String draftId,
                required String transactionId,
                required String role,
                required int createdAt,
                Value<int> rowid = const Value.absent(),
              }) => TransactionSourcesCompanion.insert(
                draftId: draftId,
                transactionId: transactionId,
                role: role,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TransactionSourcesTable, TransactionSource>(table),
                  $$TransactionSourcesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({draftId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (draftId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.draftId,
                        referencedTable: $$TransactionSourcesTableReferences._draftIdTable(db),
                        referencedColumn: $$TransactionSourcesTableReferences._draftIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$TransactionSourcesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TransactionSourcesTable,
      TransactionSource,
      $$TransactionSourcesTableFilterComposer,
      $$TransactionSourcesTableOrderingComposer,
      $$TransactionSourcesTableAnnotationComposer,
      $$TransactionSourcesTableCreateCompanionBuilder,
      $$TransactionSourcesTableUpdateCompanionBuilder,
      (TransactionSource, $$TransactionSourcesTableReferences),
      TransactionSource,
      PrefetchHooks Function({bool draftId})
    >;
typedef $$MerchantMemoryTableCreateCompanionBuilder = MerchantMemoryCompanion Function({
  required String merchantKey,
  required String categoryId,
  required int updatedAt,
  Value<int> rowid,
});
typedef $$MerchantMemoryTableUpdateCompanionBuilder = MerchantMemoryCompanion Function({
  Value<String> merchantKey,
  Value<String> categoryId,
  Value<int> updatedAt,
  Value<int> rowid,
});

class $$MerchantMemoryTableFilterComposer extends Composer<_$AppDatabase, $MerchantMemoryTable> {
  $$MerchantMemoryTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get merchantKey =>
      $composableBuilder(column: $table.merchantKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get categoryId =>
      $composableBuilder(column: $table.categoryId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$MerchantMemoryTableOrderingComposer extends Composer<_$AppDatabase, $MerchantMemoryTable> {
  $$MerchantMemoryTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get merchantKey =>
      $composableBuilder(column: $table.merchantKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get categoryId =>
      $composableBuilder(column: $table.categoryId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$MerchantMemoryTableAnnotationComposer extends Composer<_$AppDatabase, $MerchantMemoryTable> {
  $$MerchantMemoryTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get merchantKey =>
      $composableBuilder(column: $table.merchantKey, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(column: $table.categoryId, builder: (column) => column);

  GeneratedColumn<int> get updatedAt => $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$MerchantMemoryTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MerchantMemoryTable,
          MerchantMemoryData,
          $$MerchantMemoryTableFilterComposer,
          $$MerchantMemoryTableOrderingComposer,
          $$MerchantMemoryTableAnnotationComposer,
          $$MerchantMemoryTableCreateCompanionBuilder,
          $$MerchantMemoryTableUpdateCompanionBuilder,
          (MerchantMemoryData, BaseReferences<_$AppDatabase, $MerchantMemoryTable, MerchantMemoryData>),
          MerchantMemoryData,
          PrefetchHooks Function()
        > {
  $$MerchantMemoryTableTableManager(_$AppDatabase db, $MerchantMemoryTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$MerchantMemoryTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$MerchantMemoryTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$MerchantMemoryTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> merchantKey = const Value.absent(),
                Value<String> categoryId = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MerchantMemoryCompanion(
                merchantKey: merchantKey,
                categoryId: categoryId,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String merchantKey,
                required String categoryId,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => MerchantMemoryCompanion.insert(
                merchantKey: merchantKey,
                categoryId: categoryId,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MerchantMemoryTable, MerchantMemoryData>(table),
                  BaseReferences<_$AppDatabase, $MerchantMemoryTable, MerchantMemoryData>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MerchantMemoryTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MerchantMemoryTable,
      MerchantMemoryData,
      $$MerchantMemoryTableFilterComposer,
      $$MerchantMemoryTableOrderingComposer,
      $$MerchantMemoryTableAnnotationComposer,
      $$MerchantMemoryTableCreateCompanionBuilder,
      $$MerchantMemoryTableUpdateCompanionBuilder,
      (MerchantMemoryData, BaseReferences<_$AppDatabase, $MerchantMemoryTable, MerchantMemoryData>),
      MerchantMemoryData,
      PrefetchHooks Function()
    >;
typedef $$SplitPairsTableCreateCompanionBuilder = SplitPairsCompanion Function({
  required String outId,
  required String intoId,
  required int createdAt,
  Value<int> rowid,
});
typedef $$SplitPairsTableUpdateCompanionBuilder = SplitPairsCompanion Function({
  Value<String> outId,
  Value<String> intoId,
  Value<int> createdAt,
  Value<int> rowid,
});

final class $$SplitPairsTableReferences extends BaseReferences<_$AppDatabase, $SplitPairsTable, SplitPair> {
  $$SplitPairsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CaptureDraftsTable _outIdTable(_$AppDatabase db) =>
      db.captureDrafts.createAlias('split_pairs__out_id__capture_drafts__id');

  $$CaptureDraftsTableProcessedTableManager get outId {
    final $_column = $_itemColumn<String>('out_id')!;

    final manager = $$CaptureDraftsTableTableManager($_db, $_db.captureDrafts).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_outIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $CaptureDraftsTable _intoIdTable(_$AppDatabase db) =>
      db.captureDrafts.createAlias('split_pairs__into_id__capture_drafts__id');

  $$CaptureDraftsTableProcessedTableManager get intoId {
    final $_column = $_itemColumn<String>('into_id')!;

    final manager = $$CaptureDraftsTableTableManager($_db, $_db.captureDrafts).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_intoIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$SplitPairsTableFilterComposer extends Composer<_$AppDatabase, $SplitPairsTable> {
  $$SplitPairsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  $$CaptureDraftsTableFilterComposer get outId {
    final $$CaptureDraftsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.outId,
      referencedTable: $db.captureDrafts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CaptureDraftsTableFilterComposer(
            $db: $db,
            $table: $db.captureDrafts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CaptureDraftsTableFilterComposer get intoId {
    final $$CaptureDraftsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.intoId,
      referencedTable: $db.captureDrafts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CaptureDraftsTableFilterComposer(
            $db: $db,
            $table: $db.captureDrafts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SplitPairsTableOrderingComposer extends Composer<_$AppDatabase, $SplitPairsTable> {
  $$SplitPairsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  $$CaptureDraftsTableOrderingComposer get outId {
    final $$CaptureDraftsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.outId,
      referencedTable: $db.captureDrafts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CaptureDraftsTableOrderingComposer(
            $db: $db,
            $table: $db.captureDrafts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CaptureDraftsTableOrderingComposer get intoId {
    final $$CaptureDraftsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.intoId,
      referencedTable: $db.captureDrafts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CaptureDraftsTableOrderingComposer(
            $db: $db,
            $table: $db.captureDrafts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SplitPairsTableAnnotationComposer extends Composer<_$AppDatabase, $SplitPairsTable> {
  $$SplitPairsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$CaptureDraftsTableAnnotationComposer get outId {
    final $$CaptureDraftsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.outId,
      referencedTable: $db.captureDrafts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CaptureDraftsTableAnnotationComposer(
            $db: $db,
            $table: $db.captureDrafts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CaptureDraftsTableAnnotationComposer get intoId {
    final $$CaptureDraftsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.intoId,
      referencedTable: $db.captureDrafts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CaptureDraftsTableAnnotationComposer(
            $db: $db,
            $table: $db.captureDrafts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SplitPairsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SplitPairsTable,
          SplitPair,
          $$SplitPairsTableFilterComposer,
          $$SplitPairsTableOrderingComposer,
          $$SplitPairsTableAnnotationComposer,
          $$SplitPairsTableCreateCompanionBuilder,
          $$SplitPairsTableUpdateCompanionBuilder,
          (SplitPair, $$SplitPairsTableReferences),
          SplitPair,
          PrefetchHooks Function({bool outId, bool intoId})
        > {
  $$SplitPairsTableTableManager(_$AppDatabase db, $SplitPairsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SplitPairsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SplitPairsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$SplitPairsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> outId = const Value.absent(),
            Value<String> intoId = const Value.absent(),
            Value<int> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SplitPairsCompanion(outId: outId, intoId: intoId, createdAt: createdAt, rowid: rowid),
          createCompanionCallback: ({
            required String outId,
            required String intoId,
            required int createdAt,
            Value<int> rowid = const Value.absent(),
          }) => SplitPairsCompanion.insert(outId: outId, intoId: intoId, createdAt: createdAt, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable<$SplitPairsTable, SplitPair>(table), $$SplitPairsTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: ({outId = false, intoId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (outId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.outId,
                        referencedTable: $$SplitPairsTableReferences._outIdTable(db),
                        referencedColumn: $$SplitPairsTableReferences._outIdTable(db).id,
                      ) as T;
                    }
                    if (intoId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.intoId,
                        referencedTable: $$SplitPairsTableReferences._intoIdTable(db),
                        referencedColumn: $$SplitPairsTableReferences._intoIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SplitPairsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SplitPairsTable,
      SplitPair,
      $$SplitPairsTableFilterComposer,
      $$SplitPairsTableOrderingComposer,
      $$SplitPairsTableAnnotationComposer,
      $$SplitPairsTableCreateCompanionBuilder,
      $$SplitPairsTableUpdateCompanionBuilder,
      (SplitPair, $$SplitPairsTableReferences),
      SplitPair,
      PrefetchHooks Function({bool outId, bool intoId})
    >;
typedef $$IgnoredPatternsTableCreateCompanionBuilder = IgnoredPatternsCompanion Function({
  required String pattern,
  required int createdAt,
  Value<int> rowid,
});
typedef $$IgnoredPatternsTableUpdateCompanionBuilder = IgnoredPatternsCompanion Function({
  Value<String> pattern,
  Value<int> createdAt,
  Value<int> rowid,
});

class $$IgnoredPatternsTableFilterComposer extends Composer<_$AppDatabase, $IgnoredPatternsTable> {
  $$IgnoredPatternsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get pattern =>
      $composableBuilder(column: $table.pattern, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));
}

class $$IgnoredPatternsTableOrderingComposer extends Composer<_$AppDatabase, $IgnoredPatternsTable> {
  $$IgnoredPatternsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get pattern =>
      $composableBuilder(column: $table.pattern, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$IgnoredPatternsTableAnnotationComposer extends Composer<_$AppDatabase, $IgnoredPatternsTable> {
  $$IgnoredPatternsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get pattern => $composableBuilder(column: $table.pattern, builder: (column) => column);

  GeneratedColumn<int> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$IgnoredPatternsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $IgnoredPatternsTable,
          IgnoredPattern,
          $$IgnoredPatternsTableFilterComposer,
          $$IgnoredPatternsTableOrderingComposer,
          $$IgnoredPatternsTableAnnotationComposer,
          $$IgnoredPatternsTableCreateCompanionBuilder,
          $$IgnoredPatternsTableUpdateCompanionBuilder,
          (IgnoredPattern, BaseReferences<_$AppDatabase, $IgnoredPatternsTable, IgnoredPattern>),
          IgnoredPattern,
          PrefetchHooks Function()
        > {
  $$IgnoredPatternsTableTableManager(_$AppDatabase db, $IgnoredPatternsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$IgnoredPatternsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$IgnoredPatternsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$IgnoredPatternsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> pattern = const Value.absent(),
            Value<int> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => IgnoredPatternsCompanion(pattern: pattern, createdAt: createdAt, rowid: rowid),
          createCompanionCallback: ({
            required String pattern,
            required int createdAt,
            Value<int> rowid = const Value.absent(),
          }) => IgnoredPatternsCompanion.insert(pattern: pattern, createdAt: createdAt, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$IgnoredPatternsTable, IgnoredPattern>(table),
                  BaseReferences<_$AppDatabase, $IgnoredPatternsTable, IgnoredPattern>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$IgnoredPatternsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $IgnoredPatternsTable,
      IgnoredPattern,
      $$IgnoredPatternsTableFilterComposer,
      $$IgnoredPatternsTableOrderingComposer,
      $$IgnoredPatternsTableAnnotationComposer,
      $$IgnoredPatternsTableCreateCompanionBuilder,
      $$IgnoredPatternsTableUpdateCompanionBuilder,
      (IgnoredPattern, BaseReferences<_$AppDatabase, $IgnoredPatternsTable, IgnoredPattern>),
      IgnoredPattern,
      PrefetchHooks Function()
    >;
typedef $$TripsTableCreateCompanionBuilder = TripsCompanion Function({
  required String id,
  required String kind,
  required bool planned,
  required String fromPlace,
  required String toPlace,
  required String travelDate,
  Value<int?> departMinute,
  Value<int?> arriveMinute,
  Value<String?> number,
  Value<String?> operator,
  Value<String?> travelClass,
  Value<String?> coach,
  Value<String?> seat,
  Value<String?> berth,
  Value<String?> reference,
  Value<String?> bookBy,
  Value<String?> quota,
  Value<String?> tatkalClass,
  Value<int?> remindMinute,
  Value<bool?> chartPrepared,
  Value<String?> boardingFrom,
  Value<String?> vehicle,
  Value<String?> conductorPhone,
  Value<String?> platform,
  Value<String?> fileId,
  Value<String?> fileKind,
  Value<int?> filePages,
  Value<int?> cryptoFormat,
  required int createdAt,
  required int updatedAt,
  Value<int> rowid,
});
typedef $$TripsTableUpdateCompanionBuilder = TripsCompanion Function({
  Value<String> id,
  Value<String> kind,
  Value<bool> planned,
  Value<String> fromPlace,
  Value<String> toPlace,
  Value<String> travelDate,
  Value<int?> departMinute,
  Value<int?> arriveMinute,
  Value<String?> number,
  Value<String?> operator,
  Value<String?> travelClass,
  Value<String?> coach,
  Value<String?> seat,
  Value<String?> berth,
  Value<String?> reference,
  Value<String?> bookBy,
  Value<String?> quota,
  Value<String?> tatkalClass,
  Value<int?> remindMinute,
  Value<bool?> chartPrepared,
  Value<String?> boardingFrom,
  Value<String?> vehicle,
  Value<String?> conductorPhone,
  Value<String?> platform,
  Value<String?> fileId,
  Value<String?> fileKind,
  Value<int?> filePages,
  Value<int?> cryptoFormat,
  Value<int> createdAt,
  Value<int> updatedAt,
  Value<int> rowid,
});

class $$TripsTableFilterComposer extends Composer<_$AppDatabase, $TripsTable> {
  $$TripsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get planned =>
      $composableBuilder(column: $table.planned, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get fromPlace =>
      $composableBuilder(column: $table.fromPlace, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get toPlace =>
      $composableBuilder(column: $table.toPlace, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get travelDate =>
      $composableBuilder(column: $table.travelDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get departMinute =>
      $composableBuilder(column: $table.departMinute, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get arriveMinute =>
      $composableBuilder(column: $table.arriveMinute, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get number =>
      $composableBuilder(column: $table.number, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get operator =>
      $composableBuilder(column: $table.operator, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get travelClass =>
      $composableBuilder(column: $table.travelClass, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get coach =>
      $composableBuilder(column: $table.coach, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get seat => $composableBuilder(column: $table.seat, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get berth =>
      $composableBuilder(column: $table.berth, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get reference =>
      $composableBuilder(column: $table.reference, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get bookBy =>
      $composableBuilder(column: $table.bookBy, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get quota =>
      $composableBuilder(column: $table.quota, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get tatkalClass =>
      $composableBuilder(column: $table.tatkalClass, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get remindMinute =>
      $composableBuilder(column: $table.remindMinute, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get chartPrepared =>
      $composableBuilder(column: $table.chartPrepared, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get boardingFrom =>
      $composableBuilder(column: $table.boardingFrom, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get vehicle =>
      $composableBuilder(column: $table.vehicle, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get conductorPhone =>
      $composableBuilder(column: $table.conductorPhone, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get platform =>
      $composableBuilder(column: $table.platform, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get fileId =>
      $composableBuilder(column: $table.fileId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get fileKind =>
      $composableBuilder(column: $table.fileKind, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get filePages =>
      $composableBuilder(column: $table.filePages, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get cryptoFormat =>
      $composableBuilder(column: $table.cryptoFormat, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$TripsTableOrderingComposer extends Composer<_$AppDatabase, $TripsTable> {
  $$TripsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get planned =>
      $composableBuilder(column: $table.planned, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get fromPlace =>
      $composableBuilder(column: $table.fromPlace, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get toPlace =>
      $composableBuilder(column: $table.toPlace, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get travelDate =>
      $composableBuilder(column: $table.travelDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get departMinute =>
      $composableBuilder(column: $table.departMinute, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get arriveMinute =>
      $composableBuilder(column: $table.arriveMinute, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get number =>
      $composableBuilder(column: $table.number, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get operator =>
      $composableBuilder(column: $table.operator, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get travelClass =>
      $composableBuilder(column: $table.travelClass, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get coach =>
      $composableBuilder(column: $table.coach, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get seat =>
      $composableBuilder(column: $table.seat, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get berth =>
      $composableBuilder(column: $table.berth, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get reference =>
      $composableBuilder(column: $table.reference, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get bookBy =>
      $composableBuilder(column: $table.bookBy, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get quota =>
      $composableBuilder(column: $table.quota, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get tatkalClass =>
      $composableBuilder(column: $table.tatkalClass, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get remindMinute =>
      $composableBuilder(column: $table.remindMinute, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get chartPrepared =>
      $composableBuilder(column: $table.chartPrepared, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get boardingFrom =>
      $composableBuilder(column: $table.boardingFrom, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get vehicle =>
      $composableBuilder(column: $table.vehicle, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get conductorPhone =>
      $composableBuilder(column: $table.conductorPhone, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get platform =>
      $composableBuilder(column: $table.platform, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get fileId =>
      $composableBuilder(column: $table.fileId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get fileKind =>
      $composableBuilder(column: $table.fileKind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get filePages =>
      $composableBuilder(column: $table.filePages, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get cryptoFormat =>
      $composableBuilder(column: $table.cryptoFormat, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$TripsTableAnnotationComposer extends Composer<_$AppDatabase, $TripsTable> {
  $$TripsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<bool> get planned => $composableBuilder(column: $table.planned, builder: (column) => column);

  GeneratedColumn<String> get fromPlace => $composableBuilder(column: $table.fromPlace, builder: (column) => column);

  GeneratedColumn<String> get toPlace => $composableBuilder(column: $table.toPlace, builder: (column) => column);

  GeneratedColumn<String> get travelDate => $composableBuilder(column: $table.travelDate, builder: (column) => column);

  GeneratedColumn<int> get departMinute => $composableBuilder(column: $table.departMinute, builder: (column) => column);

  GeneratedColumn<int> get arriveMinute => $composableBuilder(column: $table.arriveMinute, builder: (column) => column);

  GeneratedColumn<String> get number => $composableBuilder(column: $table.number, builder: (column) => column);

  GeneratedColumn<String> get operator => $composableBuilder(column: $table.operator, builder: (column) => column);

  GeneratedColumn<String> get travelClass =>
      $composableBuilder(column: $table.travelClass, builder: (column) => column);

  GeneratedColumn<String> get coach => $composableBuilder(column: $table.coach, builder: (column) => column);

  GeneratedColumn<String> get seat => $composableBuilder(column: $table.seat, builder: (column) => column);

  GeneratedColumn<String> get berth => $composableBuilder(column: $table.berth, builder: (column) => column);

  GeneratedColumn<String> get reference => $composableBuilder(column: $table.reference, builder: (column) => column);

  GeneratedColumn<String> get bookBy => $composableBuilder(column: $table.bookBy, builder: (column) => column);

  GeneratedColumn<String> get quota => $composableBuilder(column: $table.quota, builder: (column) => column);

  GeneratedColumn<String> get tatkalClass =>
      $composableBuilder(column: $table.tatkalClass, builder: (column) => column);

  GeneratedColumn<int> get remindMinute => $composableBuilder(column: $table.remindMinute, builder: (column) => column);

  GeneratedColumn<bool> get chartPrepared =>
      $composableBuilder(column: $table.chartPrepared, builder: (column) => column);

  GeneratedColumn<String> get boardingFrom =>
      $composableBuilder(column: $table.boardingFrom, builder: (column) => column);

  GeneratedColumn<String> get vehicle => $composableBuilder(column: $table.vehicle, builder: (column) => column);

  GeneratedColumn<String> get conductorPhone =>
      $composableBuilder(column: $table.conductorPhone, builder: (column) => column);

  GeneratedColumn<String> get platform => $composableBuilder(column: $table.platform, builder: (column) => column);

  GeneratedColumn<String> get fileId => $composableBuilder(column: $table.fileId, builder: (column) => column);

  GeneratedColumn<String> get fileKind => $composableBuilder(column: $table.fileKind, builder: (column) => column);

  GeneratedColumn<int> get filePages => $composableBuilder(column: $table.filePages, builder: (column) => column);

  GeneratedColumn<int> get cryptoFormat => $composableBuilder(column: $table.cryptoFormat, builder: (column) => column);

  GeneratedColumn<int> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt => $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$TripsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TripsTable,
          TripRow,
          $$TripsTableFilterComposer,
          $$TripsTableOrderingComposer,
          $$TripsTableAnnotationComposer,
          $$TripsTableCreateCompanionBuilder,
          $$TripsTableUpdateCompanionBuilder,
          (TripRow, BaseReferences<_$AppDatabase, $TripsTable, TripRow>),
          TripRow,
          PrefetchHooks Function()
        > {
  $$TripsTableTableManager(_$AppDatabase db, $TripsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$TripsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$TripsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$TripsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<bool> planned = const Value.absent(),
                Value<String> fromPlace = const Value.absent(),
                Value<String> toPlace = const Value.absent(),
                Value<String> travelDate = const Value.absent(),
                Value<int?> departMinute = const Value.absent(),
                Value<int?> arriveMinute = const Value.absent(),
                Value<String?> number = const Value.absent(),
                Value<String?> operator = const Value.absent(),
                Value<String?> travelClass = const Value.absent(),
                Value<String?> coach = const Value.absent(),
                Value<String?> seat = const Value.absent(),
                Value<String?> berth = const Value.absent(),
                Value<String?> reference = const Value.absent(),
                Value<String?> bookBy = const Value.absent(),
                Value<String?> quota = const Value.absent(),
                Value<String?> tatkalClass = const Value.absent(),
                Value<int?> remindMinute = const Value.absent(),
                Value<bool?> chartPrepared = const Value.absent(),
                Value<String?> boardingFrom = const Value.absent(),
                Value<String?> vehicle = const Value.absent(),
                Value<String?> conductorPhone = const Value.absent(),
                Value<String?> platform = const Value.absent(),
                Value<String?> fileId = const Value.absent(),
                Value<String?> fileKind = const Value.absent(),
                Value<int?> filePages = const Value.absent(),
                Value<int?> cryptoFormat = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TripsCompanion(
                id: id,
                kind: kind,
                planned: planned,
                fromPlace: fromPlace,
                toPlace: toPlace,
                travelDate: travelDate,
                departMinute: departMinute,
                arriveMinute: arriveMinute,
                number: number,
                operator: operator,
                travelClass: travelClass,
                coach: coach,
                seat: seat,
                berth: berth,
                reference: reference,
                bookBy: bookBy,
                quota: quota,
                tatkalClass: tatkalClass,
                remindMinute: remindMinute,
                chartPrepared: chartPrepared,
                boardingFrom: boardingFrom,
                vehicle: vehicle,
                conductorPhone: conductorPhone,
                platform: platform,
                fileId: fileId,
                fileKind: fileKind,
                filePages: filePages,
                cryptoFormat: cryptoFormat,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String kind,
                required bool planned,
                required String fromPlace,
                required String toPlace,
                required String travelDate,
                Value<int?> departMinute = const Value.absent(),
                Value<int?> arriveMinute = const Value.absent(),
                Value<String?> number = const Value.absent(),
                Value<String?> operator = const Value.absent(),
                Value<String?> travelClass = const Value.absent(),
                Value<String?> coach = const Value.absent(),
                Value<String?> seat = const Value.absent(),
                Value<String?> berth = const Value.absent(),
                Value<String?> reference = const Value.absent(),
                Value<String?> bookBy = const Value.absent(),
                Value<String?> quota = const Value.absent(),
                Value<String?> tatkalClass = const Value.absent(),
                Value<int?> remindMinute = const Value.absent(),
                Value<bool?> chartPrepared = const Value.absent(),
                Value<String?> boardingFrom = const Value.absent(),
                Value<String?> vehicle = const Value.absent(),
                Value<String?> conductorPhone = const Value.absent(),
                Value<String?> platform = const Value.absent(),
                Value<String?> fileId = const Value.absent(),
                Value<String?> fileKind = const Value.absent(),
                Value<int?> filePages = const Value.absent(),
                Value<int?> cryptoFormat = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => TripsCompanion.insert(
                id: id,
                kind: kind,
                planned: planned,
                fromPlace: fromPlace,
                toPlace: toPlace,
                travelDate: travelDate,
                departMinute: departMinute,
                arriveMinute: arriveMinute,
                number: number,
                operator: operator,
                travelClass: travelClass,
                coach: coach,
                seat: seat,
                berth: berth,
                reference: reference,
                bookBy: bookBy,
                quota: quota,
                tatkalClass: tatkalClass,
                remindMinute: remindMinute,
                chartPrepared: chartPrepared,
                boardingFrom: boardingFrom,
                vehicle: vehicle,
                conductorPhone: conductorPhone,
                platform: platform,
                fileId: fileId,
                fileKind: fileKind,
                filePages: filePages,
                cryptoFormat: cryptoFormat,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TripsTable, TripRow>(table),
                  BaseReferences<_$AppDatabase, $TripsTable, TripRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TripsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TripsTable,
      TripRow,
      $$TripsTableFilterComposer,
      $$TripsTableOrderingComposer,
      $$TripsTableAnnotationComposer,
      $$TripsTableCreateCompanionBuilder,
      $$TripsTableUpdateCompanionBuilder,
      (TripRow, BaseReferences<_$AppDatabase, $TripsTable, TripRow>),
      TripRow,
      PrefetchHooks Function()
    >;
typedef $$TicketDraftsTableCreateCompanionBuilder = TicketDraftsCompanion Function({
  required String id,
  required String identity,
  required String source,
  Value<String?> senderCode,
  required int receivedAt,
  required String kind,
  required String reference,
  Value<String?> travelDate,
  Value<int?> departMinute,
  Value<String?> trainNumber,
  Value<String?> fromPlace,
  Value<String?> toPlace,
  Value<String?> travelClass,
  Value<String?> coach,
  Value<String?> seat,
  Value<String?> berth,
  Value<String?> seatStatus,
  Value<String?> boardingFrom,
  Value<bool?> chartPrepared,
  Value<String?> vehicle,
  Value<String?> conductorPhone,
  Value<String?> busRoute,
  Value<String?> platform,
  required String status,
  Value<String?> tripId,
  required int createdAt,
  required int updatedAt,
  Value<int> rowid,
});
typedef $$TicketDraftsTableUpdateCompanionBuilder = TicketDraftsCompanion Function({
  Value<String> id,
  Value<String> identity,
  Value<String> source,
  Value<String?> senderCode,
  Value<int> receivedAt,
  Value<String> kind,
  Value<String> reference,
  Value<String?> travelDate,
  Value<int?> departMinute,
  Value<String?> trainNumber,
  Value<String?> fromPlace,
  Value<String?> toPlace,
  Value<String?> travelClass,
  Value<String?> coach,
  Value<String?> seat,
  Value<String?> berth,
  Value<String?> seatStatus,
  Value<String?> boardingFrom,
  Value<bool?> chartPrepared,
  Value<String?> vehicle,
  Value<String?> conductorPhone,
  Value<String?> busRoute,
  Value<String?> platform,
  Value<String> status,
  Value<String?> tripId,
  Value<int> createdAt,
  Value<int> updatedAt,
  Value<int> rowid,
});

class $$TicketDraftsTableFilterComposer extends Composer<_$AppDatabase, $TicketDraftsTable> {
  $$TicketDraftsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get identity =>
      $composableBuilder(column: $table.identity, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get senderCode =>
      $composableBuilder(column: $table.senderCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get receivedAt =>
      $composableBuilder(column: $table.receivedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get reference =>
      $composableBuilder(column: $table.reference, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get travelDate =>
      $composableBuilder(column: $table.travelDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get departMinute =>
      $composableBuilder(column: $table.departMinute, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get trainNumber =>
      $composableBuilder(column: $table.trainNumber, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get fromPlace =>
      $composableBuilder(column: $table.fromPlace, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get toPlace =>
      $composableBuilder(column: $table.toPlace, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get travelClass =>
      $composableBuilder(column: $table.travelClass, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get coach =>
      $composableBuilder(column: $table.coach, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get seat => $composableBuilder(column: $table.seat, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get berth =>
      $composableBuilder(column: $table.berth, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get seatStatus =>
      $composableBuilder(column: $table.seatStatus, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get boardingFrom =>
      $composableBuilder(column: $table.boardingFrom, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get chartPrepared =>
      $composableBuilder(column: $table.chartPrepared, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get vehicle =>
      $composableBuilder(column: $table.vehicle, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get conductorPhone =>
      $composableBuilder(column: $table.conductorPhone, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get busRoute =>
      $composableBuilder(column: $table.busRoute, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get platform =>
      $composableBuilder(column: $table.platform, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get tripId =>
      $composableBuilder(column: $table.tripId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$TicketDraftsTableOrderingComposer extends Composer<_$AppDatabase, $TicketDraftsTable> {
  $$TicketDraftsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get identity =>
      $composableBuilder(column: $table.identity, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get senderCode =>
      $composableBuilder(column: $table.senderCode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get receivedAt =>
      $composableBuilder(column: $table.receivedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get reference =>
      $composableBuilder(column: $table.reference, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get travelDate =>
      $composableBuilder(column: $table.travelDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get departMinute =>
      $composableBuilder(column: $table.departMinute, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get trainNumber =>
      $composableBuilder(column: $table.trainNumber, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get fromPlace =>
      $composableBuilder(column: $table.fromPlace, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get toPlace =>
      $composableBuilder(column: $table.toPlace, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get travelClass =>
      $composableBuilder(column: $table.travelClass, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get coach =>
      $composableBuilder(column: $table.coach, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get seat =>
      $composableBuilder(column: $table.seat, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get berth =>
      $composableBuilder(column: $table.berth, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get seatStatus =>
      $composableBuilder(column: $table.seatStatus, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get boardingFrom =>
      $composableBuilder(column: $table.boardingFrom, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get chartPrepared =>
      $composableBuilder(column: $table.chartPrepared, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get vehicle =>
      $composableBuilder(column: $table.vehicle, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get conductorPhone =>
      $composableBuilder(column: $table.conductorPhone, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get busRoute =>
      $composableBuilder(column: $table.busRoute, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get platform =>
      $composableBuilder(column: $table.platform, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get tripId =>
      $composableBuilder(column: $table.tripId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$TicketDraftsTableAnnotationComposer extends Composer<_$AppDatabase, $TicketDraftsTable> {
  $$TicketDraftsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get identity => $composableBuilder(column: $table.identity, builder: (column) => column);

  GeneratedColumn<String> get source => $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get senderCode => $composableBuilder(column: $table.senderCode, builder: (column) => column);

  GeneratedColumn<int> get receivedAt => $composableBuilder(column: $table.receivedAt, builder: (column) => column);

  GeneratedColumn<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get reference => $composableBuilder(column: $table.reference, builder: (column) => column);

  GeneratedColumn<String> get travelDate => $composableBuilder(column: $table.travelDate, builder: (column) => column);

  GeneratedColumn<int> get departMinute => $composableBuilder(column: $table.departMinute, builder: (column) => column);

  GeneratedColumn<String> get trainNumber =>
      $composableBuilder(column: $table.trainNumber, builder: (column) => column);

  GeneratedColumn<String> get fromPlace => $composableBuilder(column: $table.fromPlace, builder: (column) => column);

  GeneratedColumn<String> get toPlace => $composableBuilder(column: $table.toPlace, builder: (column) => column);

  GeneratedColumn<String> get travelClass =>
      $composableBuilder(column: $table.travelClass, builder: (column) => column);

  GeneratedColumn<String> get coach => $composableBuilder(column: $table.coach, builder: (column) => column);

  GeneratedColumn<String> get seat => $composableBuilder(column: $table.seat, builder: (column) => column);

  GeneratedColumn<String> get berth => $composableBuilder(column: $table.berth, builder: (column) => column);

  GeneratedColumn<String> get seatStatus => $composableBuilder(column: $table.seatStatus, builder: (column) => column);

  GeneratedColumn<String> get boardingFrom =>
      $composableBuilder(column: $table.boardingFrom, builder: (column) => column);

  GeneratedColumn<bool> get chartPrepared =>
      $composableBuilder(column: $table.chartPrepared, builder: (column) => column);

  GeneratedColumn<String> get vehicle => $composableBuilder(column: $table.vehicle, builder: (column) => column);

  GeneratedColumn<String> get conductorPhone =>
      $composableBuilder(column: $table.conductorPhone, builder: (column) => column);

  GeneratedColumn<String> get busRoute => $composableBuilder(column: $table.busRoute, builder: (column) => column);

  GeneratedColumn<String> get platform => $composableBuilder(column: $table.platform, builder: (column) => column);

  GeneratedColumn<String> get status => $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get tripId => $composableBuilder(column: $table.tripId, builder: (column) => column);

  GeneratedColumn<int> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt => $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$TicketDraftsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TicketDraftsTable,
          TicketDraftRow,
          $$TicketDraftsTableFilterComposer,
          $$TicketDraftsTableOrderingComposer,
          $$TicketDraftsTableAnnotationComposer,
          $$TicketDraftsTableCreateCompanionBuilder,
          $$TicketDraftsTableUpdateCompanionBuilder,
          (TicketDraftRow, BaseReferences<_$AppDatabase, $TicketDraftsTable, TicketDraftRow>),
          TicketDraftRow,
          PrefetchHooks Function()
        > {
  $$TicketDraftsTableTableManager(_$AppDatabase db, $TicketDraftsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$TicketDraftsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$TicketDraftsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$TicketDraftsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> identity = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String?> senderCode = const Value.absent(),
                Value<int> receivedAt = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> reference = const Value.absent(),
                Value<String?> travelDate = const Value.absent(),
                Value<int?> departMinute = const Value.absent(),
                Value<String?> trainNumber = const Value.absent(),
                Value<String?> fromPlace = const Value.absent(),
                Value<String?> toPlace = const Value.absent(),
                Value<String?> travelClass = const Value.absent(),
                Value<String?> coach = const Value.absent(),
                Value<String?> seat = const Value.absent(),
                Value<String?> berth = const Value.absent(),
                Value<String?> seatStatus = const Value.absent(),
                Value<String?> boardingFrom = const Value.absent(),
                Value<bool?> chartPrepared = const Value.absent(),
                Value<String?> vehicle = const Value.absent(),
                Value<String?> conductorPhone = const Value.absent(),
                Value<String?> busRoute = const Value.absent(),
                Value<String?> platform = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> tripId = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TicketDraftsCompanion(
                id: id,
                identity: identity,
                source: source,
                senderCode: senderCode,
                receivedAt: receivedAt,
                kind: kind,
                reference: reference,
                travelDate: travelDate,
                departMinute: departMinute,
                trainNumber: trainNumber,
                fromPlace: fromPlace,
                toPlace: toPlace,
                travelClass: travelClass,
                coach: coach,
                seat: seat,
                berth: berth,
                seatStatus: seatStatus,
                boardingFrom: boardingFrom,
                chartPrepared: chartPrepared,
                vehicle: vehicle,
                conductorPhone: conductorPhone,
                busRoute: busRoute,
                platform: platform,
                status: status,
                tripId: tripId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String identity,
                required String source,
                Value<String?> senderCode = const Value.absent(),
                required int receivedAt,
                required String kind,
                required String reference,
                Value<String?> travelDate = const Value.absent(),
                Value<int?> departMinute = const Value.absent(),
                Value<String?> trainNumber = const Value.absent(),
                Value<String?> fromPlace = const Value.absent(),
                Value<String?> toPlace = const Value.absent(),
                Value<String?> travelClass = const Value.absent(),
                Value<String?> coach = const Value.absent(),
                Value<String?> seat = const Value.absent(),
                Value<String?> berth = const Value.absent(),
                Value<String?> seatStatus = const Value.absent(),
                Value<String?> boardingFrom = const Value.absent(),
                Value<bool?> chartPrepared = const Value.absent(),
                Value<String?> vehicle = const Value.absent(),
                Value<String?> conductorPhone = const Value.absent(),
                Value<String?> busRoute = const Value.absent(),
                Value<String?> platform = const Value.absent(),
                required String status,
                Value<String?> tripId = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => TicketDraftsCompanion.insert(
                id: id,
                identity: identity,
                source: source,
                senderCode: senderCode,
                receivedAt: receivedAt,
                kind: kind,
                reference: reference,
                travelDate: travelDate,
                departMinute: departMinute,
                trainNumber: trainNumber,
                fromPlace: fromPlace,
                toPlace: toPlace,
                travelClass: travelClass,
                coach: coach,
                seat: seat,
                berth: berth,
                seatStatus: seatStatus,
                boardingFrom: boardingFrom,
                chartPrepared: chartPrepared,
                vehicle: vehicle,
                conductorPhone: conductorPhone,
                busRoute: busRoute,
                platform: platform,
                status: status,
                tripId: tripId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TicketDraftsTable, TicketDraftRow>(table),
                  BaseReferences<_$AppDatabase, $TicketDraftsTable, TicketDraftRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TicketDraftsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TicketDraftsTable,
      TicketDraftRow,
      $$TicketDraftsTableFilterComposer,
      $$TicketDraftsTableOrderingComposer,
      $$TicketDraftsTableAnnotationComposer,
      $$TicketDraftsTableCreateCompanionBuilder,
      $$TicketDraftsTableUpdateCompanionBuilder,
      (TicketDraftRow, BaseReferences<_$AppDatabase, $TicketDraftsTable, TicketDraftRow>),
      TicketDraftRow,
      PrefetchHooks Function()
    >;
typedef $$ShowsTableCreateCompanionBuilder = ShowsCompanion Function({
  required String id,
  required String app,
  required String bookingId,
  required String title,
  Value<String?> certificate,
  Value<String?> language,
  Value<String?> format,
  required String venue,
  Value<String?> screen,
  Value<String?> city,
  required String showDate,
  required int startMinute,
  Value<String?> seatClass,
  required String seats,
  Value<int?> tickets,
  Value<String?> qrText,
  Value<int?> totalPaise,
  Value<String?> pictureUrl,
  Value<String?> pictureId,
  Value<String?> ticketUrl,
  required String status,
  required int receivedAt,
  required int createdAt,
  required int updatedAt,
  Value<int> rowid,
});
typedef $$ShowsTableUpdateCompanionBuilder = ShowsCompanion Function({
  Value<String> id,
  Value<String> app,
  Value<String> bookingId,
  Value<String> title,
  Value<String?> certificate,
  Value<String?> language,
  Value<String?> format,
  Value<String> venue,
  Value<String?> screen,
  Value<String?> city,
  Value<String> showDate,
  Value<int> startMinute,
  Value<String?> seatClass,
  Value<String> seats,
  Value<int?> tickets,
  Value<String?> qrText,
  Value<int?> totalPaise,
  Value<String?> pictureUrl,
  Value<String?> pictureId,
  Value<String?> ticketUrl,
  Value<String> status,
  Value<int> receivedAt,
  Value<int> createdAt,
  Value<int> updatedAt,
  Value<int> rowid,
});

class $$ShowsTableFilterComposer extends Composer<_$AppDatabase, $ShowsTable> {
  $$ShowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get app => $composableBuilder(column: $table.app, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get bookingId =>
      $composableBuilder(column: $table.bookingId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get certificate =>
      $composableBuilder(column: $table.certificate, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get format =>
      $composableBuilder(column: $table.format, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get venue =>
      $composableBuilder(column: $table.venue, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get screen =>
      $composableBuilder(column: $table.screen, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get city => $composableBuilder(column: $table.city, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get showDate =>
      $composableBuilder(column: $table.showDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get startMinute =>
      $composableBuilder(column: $table.startMinute, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get seatClass =>
      $composableBuilder(column: $table.seatClass, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get seats =>
      $composableBuilder(column: $table.seats, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get tickets =>
      $composableBuilder(column: $table.tickets, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get qrText =>
      $composableBuilder(column: $table.qrText, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get totalPaise =>
      $composableBuilder(column: $table.totalPaise, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get pictureUrl =>
      $composableBuilder(column: $table.pictureUrl, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get pictureId =>
      $composableBuilder(column: $table.pictureId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get ticketUrl =>
      $composableBuilder(column: $table.ticketUrl, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get receivedAt =>
      $composableBuilder(column: $table.receivedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$ShowsTableOrderingComposer extends Composer<_$AppDatabase, $ShowsTable> {
  $$ShowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get app =>
      $composableBuilder(column: $table.app, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get bookingId =>
      $composableBuilder(column: $table.bookingId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get certificate =>
      $composableBuilder(column: $table.certificate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get format =>
      $composableBuilder(column: $table.format, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get venue =>
      $composableBuilder(column: $table.venue, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get screen =>
      $composableBuilder(column: $table.screen, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get city =>
      $composableBuilder(column: $table.city, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get showDate =>
      $composableBuilder(column: $table.showDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get startMinute =>
      $composableBuilder(column: $table.startMinute, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get seatClass =>
      $composableBuilder(column: $table.seatClass, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get seats =>
      $composableBuilder(column: $table.seats, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get tickets =>
      $composableBuilder(column: $table.tickets, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get qrText =>
      $composableBuilder(column: $table.qrText, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get totalPaise =>
      $composableBuilder(column: $table.totalPaise, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get pictureUrl =>
      $composableBuilder(column: $table.pictureUrl, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get pictureId =>
      $composableBuilder(column: $table.pictureId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get ticketUrl =>
      $composableBuilder(column: $table.ticketUrl, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get receivedAt =>
      $composableBuilder(column: $table.receivedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$ShowsTableAnnotationComposer extends Composer<_$AppDatabase, $ShowsTable> {
  $$ShowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get app => $composableBuilder(column: $table.app, builder: (column) => column);

  GeneratedColumn<String> get bookingId => $composableBuilder(column: $table.bookingId, builder: (column) => column);

  GeneratedColumn<String> get title => $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get certificate =>
      $composableBuilder(column: $table.certificate, builder: (column) => column);

  GeneratedColumn<String> get language => $composableBuilder(column: $table.language, builder: (column) => column);

  GeneratedColumn<String> get format => $composableBuilder(column: $table.format, builder: (column) => column);

  GeneratedColumn<String> get venue => $composableBuilder(column: $table.venue, builder: (column) => column);

  GeneratedColumn<String> get screen => $composableBuilder(column: $table.screen, builder: (column) => column);

  GeneratedColumn<String> get city => $composableBuilder(column: $table.city, builder: (column) => column);

  GeneratedColumn<String> get showDate => $composableBuilder(column: $table.showDate, builder: (column) => column);

  GeneratedColumn<int> get startMinute => $composableBuilder(column: $table.startMinute, builder: (column) => column);

  GeneratedColumn<String> get seatClass => $composableBuilder(column: $table.seatClass, builder: (column) => column);

  GeneratedColumn<String> get seats => $composableBuilder(column: $table.seats, builder: (column) => column);

  GeneratedColumn<int> get tickets => $composableBuilder(column: $table.tickets, builder: (column) => column);

  GeneratedColumn<String> get qrText => $composableBuilder(column: $table.qrText, builder: (column) => column);

  GeneratedColumn<int> get totalPaise => $composableBuilder(column: $table.totalPaise, builder: (column) => column);

  GeneratedColumn<String> get pictureUrl => $composableBuilder(column: $table.pictureUrl, builder: (column) => column);

  GeneratedColumn<String> get pictureId => $composableBuilder(column: $table.pictureId, builder: (column) => column);

  GeneratedColumn<String> get ticketUrl => $composableBuilder(column: $table.ticketUrl, builder: (column) => column);

  GeneratedColumn<String> get status => $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get receivedAt => $composableBuilder(column: $table.receivedAt, builder: (column) => column);

  GeneratedColumn<int> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt => $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$ShowsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ShowsTable,
          ShowRow,
          $$ShowsTableFilterComposer,
          $$ShowsTableOrderingComposer,
          $$ShowsTableAnnotationComposer,
          $$ShowsTableCreateCompanionBuilder,
          $$ShowsTableUpdateCompanionBuilder,
          (ShowRow, BaseReferences<_$AppDatabase, $ShowsTable, ShowRow>),
          ShowRow,
          PrefetchHooks Function()
        > {
  $$ShowsTableTableManager(_$AppDatabase db, $ShowsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ShowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ShowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$ShowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> app = const Value.absent(),
                Value<String> bookingId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> certificate = const Value.absent(),
                Value<String?> language = const Value.absent(),
                Value<String?> format = const Value.absent(),
                Value<String> venue = const Value.absent(),
                Value<String?> screen = const Value.absent(),
                Value<String?> city = const Value.absent(),
                Value<String> showDate = const Value.absent(),
                Value<int> startMinute = const Value.absent(),
                Value<String?> seatClass = const Value.absent(),
                Value<String> seats = const Value.absent(),
                Value<int?> tickets = const Value.absent(),
                Value<String?> qrText = const Value.absent(),
                Value<int?> totalPaise = const Value.absent(),
                Value<String?> pictureUrl = const Value.absent(),
                Value<String?> pictureId = const Value.absent(),
                Value<String?> ticketUrl = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> receivedAt = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ShowsCompanion(
                id: id,
                app: app,
                bookingId: bookingId,
                title: title,
                certificate: certificate,
                language: language,
                format: format,
                venue: venue,
                screen: screen,
                city: city,
                showDate: showDate,
                startMinute: startMinute,
                seatClass: seatClass,
                seats: seats,
                tickets: tickets,
                qrText: qrText,
                totalPaise: totalPaise,
                pictureUrl: pictureUrl,
                pictureId: pictureId,
                ticketUrl: ticketUrl,
                status: status,
                receivedAt: receivedAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String app,
                required String bookingId,
                required String title,
                Value<String?> certificate = const Value.absent(),
                Value<String?> language = const Value.absent(),
                Value<String?> format = const Value.absent(),
                required String venue,
                Value<String?> screen = const Value.absent(),
                Value<String?> city = const Value.absent(),
                required String showDate,
                required int startMinute,
                Value<String?> seatClass = const Value.absent(),
                required String seats,
                Value<int?> tickets = const Value.absent(),
                Value<String?> qrText = const Value.absent(),
                Value<int?> totalPaise = const Value.absent(),
                Value<String?> pictureUrl = const Value.absent(),
                Value<String?> pictureId = const Value.absent(),
                Value<String?> ticketUrl = const Value.absent(),
                required String status,
                required int receivedAt,
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => ShowsCompanion.insert(
                id: id,
                app: app,
                bookingId: bookingId,
                title: title,
                certificate: certificate,
                language: language,
                format: format,
                venue: venue,
                screen: screen,
                city: city,
                showDate: showDate,
                startMinute: startMinute,
                seatClass: seatClass,
                seats: seats,
                tickets: tickets,
                qrText: qrText,
                totalPaise: totalPaise,
                pictureUrl: pictureUrl,
                pictureId: pictureId,
                ticketUrl: ticketUrl,
                status: status,
                receivedAt: receivedAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ShowsTable, ShowRow>(table),
                  BaseReferences<_$AppDatabase, $ShowsTable, ShowRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ShowsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ShowsTable,
      ShowRow,
      $$ShowsTableFilterComposer,
      $$ShowsTableOrderingComposer,
      $$ShowsTableAnnotationComposer,
      $$ShowsTableCreateCompanionBuilder,
      $$ShowsTableUpdateCompanionBuilder,
      (ShowRow, BaseReferences<_$AppDatabase, $ShowsTable, ShowRow>),
      ShowRow,
      PrefetchHooks Function()
    >;
typedef $$NotesTableCreateCompanionBuilder = NotesCompanion Function({
  required String id,
  required String title,
  required String kind,
  required String body,
  required String colour,
  required bool pinned,
  required int createdAt,
  required int updatedAt,
  Value<int> rowid,
});
typedef $$NotesTableUpdateCompanionBuilder = NotesCompanion Function({
  Value<String> id,
  Value<String> title,
  Value<String> kind,
  Value<String> body,
  Value<String> colour,
  Value<bool> pinned,
  Value<int> createdAt,
  Value<int> updatedAt,
  Value<int> rowid,
});

final class $$NotesTableReferences extends BaseReferences<_$AppDatabase, $NotesTable, NoteRow> {
  $$NotesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$NoteItemsTable, List<NoteItemRow>> _noteItemsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.noteItems, aliasName: 'notes__id__note_items__note_id');

  $$NoteItemsTableProcessedTableManager get noteItemsRefs {
    final manager = $$NoteItemsTableTableManager(
      $_db,
      $_db.noteItems,
    ).filter((f) => f.noteId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_noteItemsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$NotesTableFilterComposer extends Composer<_$AppDatabase, $NotesTable> {
  $$NotesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get body => $composableBuilder(column: $table.body, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get colour =>
      $composableBuilder(column: $table.colour, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get pinned =>
      $composableBuilder(column: $table.pinned, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  Expression<bool> noteItemsRefs(Expression<bool> Function($$NoteItemsTableFilterComposer f) f) {
    final $$NoteItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.noteItems,
      getReferencedColumn: (t) => t.noteId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$NoteItemsTableFilterComposer(
            $db: $db,
            $table: $db.noteItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$NotesTableOrderingComposer extends Composer<_$AppDatabase, $NotesTable> {
  $$NotesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get colour =>
      $composableBuilder(column: $table.colour, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get pinned =>
      $composableBuilder(column: $table.pinned, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$NotesTableAnnotationComposer extends Composer<_$AppDatabase, $NotesTable> {
  $$NotesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title => $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get body => $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<String> get colour => $composableBuilder(column: $table.colour, builder: (column) => column);

  GeneratedColumn<bool> get pinned => $composableBuilder(column: $table.pinned, builder: (column) => column);

  GeneratedColumn<int> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt => $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> noteItemsRefs<T extends Object>(Expression<T> Function($$NoteItemsTableAnnotationComposer a) f) {
    final $$NoteItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.noteItems,
      getReferencedColumn: (t) => t.noteId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$NoteItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.noteItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$NotesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $NotesTable,
          NoteRow,
          $$NotesTableFilterComposer,
          $$NotesTableOrderingComposer,
          $$NotesTableAnnotationComposer,
          $$NotesTableCreateCompanionBuilder,
          $$NotesTableUpdateCompanionBuilder,
          (NoteRow, $$NotesTableReferences),
          NoteRow,
          PrefetchHooks Function({bool noteItemsRefs})
        > {
  $$NotesTableTableManager(_$AppDatabase db, $NotesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$NotesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$NotesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$NotesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<String> colour = const Value.absent(),
                Value<bool> pinned = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NotesCompanion(
                id: id,
                title: title,
                kind: kind,
                body: body,
                colour: colour,
                pinned: pinned,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String title,
                required String kind,
                required String body,
                required String colour,
                required bool pinned,
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => NotesCompanion.insert(
                id: id,
                title: title,
                kind: kind,
                body: body,
                colour: colour,
                pinned: pinned,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable<$NotesTable, NoteRow>(table), $$NotesTableReferences(db, table, e))).toList(),
          prefetchHooksCallback: ({noteItemsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (noteItemsRefs) db.noteItems],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (noteItemsRefs)
                    await $_getPrefetchedDataByColumns<NoteRow, $NotesTable, NoteItemRow, $NoteItemsTable>(
                      currentTable: table,
                      referencedTable: $$NotesTableReferences._noteItemsRefsTable(db),
                      managerFromTypedResult: (p0) => $$NotesTableReferences(db, table, p0).noteItemsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'note_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$NotesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $NotesTable,
      NoteRow,
      $$NotesTableFilterComposer,
      $$NotesTableOrderingComposer,
      $$NotesTableAnnotationComposer,
      $$NotesTableCreateCompanionBuilder,
      $$NotesTableUpdateCompanionBuilder,
      (NoteRow, $$NotesTableReferences),
      NoteRow,
      PrefetchHooks Function({bool noteItemsRefs})
    >;
typedef $$NoteItemsTableCreateCompanionBuilder = NoteItemsCompanion Function({
  required String noteId,
  required int position,
  required String itemText,
  required bool done,
  Value<int> rowid,
});
typedef $$NoteItemsTableUpdateCompanionBuilder = NoteItemsCompanion Function({
  Value<String> noteId,
  Value<int> position,
  Value<String> itemText,
  Value<bool> done,
  Value<int> rowid,
});

final class $$NoteItemsTableReferences extends BaseReferences<_$AppDatabase, $NoteItemsTable, NoteItemRow> {
  $$NoteItemsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $NotesTable _noteIdTable(_$AppDatabase db) => db.notes.createAlias('note_items__note_id__notes__id');

  $$NotesTableProcessedTableManager get noteId {
    final $_column = $_itemColumn<String>('note_id')!;

    final manager = $$NotesTableTableManager($_db, $_db.notes).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_noteIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$NoteItemsTableFilterComposer extends Composer<_$AppDatabase, $NoteItemsTable> {
  $$NoteItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get itemText =>
      $composableBuilder(column: $table.itemText, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get done => $composableBuilder(column: $table.done, builder: (column) => ColumnFilters(column));

  $$NotesTableFilterComposer get noteId {
    final $$NotesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.noteId,
      referencedTable: $db.notes,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$NotesTableFilterComposer(
            $db: $db,
            $table: $db.notes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$NoteItemsTableOrderingComposer extends Composer<_$AppDatabase, $NoteItemsTable> {
  $$NoteItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get itemText =>
      $composableBuilder(column: $table.itemText, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get done =>
      $composableBuilder(column: $table.done, builder: (column) => ColumnOrderings(column));

  $$NotesTableOrderingComposer get noteId {
    final $$NotesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.noteId,
      referencedTable: $db.notes,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$NotesTableOrderingComposer(
            $db: $db,
            $table: $db.notes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$NoteItemsTableAnnotationComposer extends Composer<_$AppDatabase, $NoteItemsTable> {
  $$NoteItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get position => $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get itemText => $composableBuilder(column: $table.itemText, builder: (column) => column);

  GeneratedColumn<bool> get done => $composableBuilder(column: $table.done, builder: (column) => column);

  $$NotesTableAnnotationComposer get noteId {
    final $$NotesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.noteId,
      referencedTable: $db.notes,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$NotesTableAnnotationComposer(
            $db: $db,
            $table: $db.notes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$NoteItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $NoteItemsTable,
          NoteItemRow,
          $$NoteItemsTableFilterComposer,
          $$NoteItemsTableOrderingComposer,
          $$NoteItemsTableAnnotationComposer,
          $$NoteItemsTableCreateCompanionBuilder,
          $$NoteItemsTableUpdateCompanionBuilder,
          (NoteItemRow, $$NoteItemsTableReferences),
          NoteItemRow,
          PrefetchHooks Function({bool noteId})
        > {
  $$NoteItemsTableTableManager(_$AppDatabase db, $NoteItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$NoteItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$NoteItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$NoteItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> noteId = const Value.absent(),
            Value<int> position = const Value.absent(),
            Value<String> itemText = const Value.absent(),
            Value<bool> done = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => NoteItemsCompanion(noteId: noteId, position: position, itemText: itemText, done: done, rowid: rowid),
          createCompanionCallback:
              ({
                required String noteId,
                required int position,
                required String itemText,
                required bool done,
                Value<int> rowid = const Value.absent(),
              }) => NoteItemsCompanion.insert(
                noteId: noteId,
                position: position,
                itemText: itemText,
                done: done,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable<$NoteItemsTable, NoteItemRow>(table), $$NoteItemsTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: ({noteId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (noteId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.noteId,
                        referencedTable: $$NoteItemsTableReferences._noteIdTable(db),
                        referencedColumn: $$NoteItemsTableReferences._noteIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$NoteItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $NoteItemsTable,
      NoteItemRow,
      $$NoteItemsTableFilterComposer,
      $$NoteItemsTableOrderingComposer,
      $$NoteItemsTableAnnotationComposer,
      $$NoteItemsTableCreateCompanionBuilder,
      $$NoteItemsTableUpdateCompanionBuilder,
      (NoteItemRow, $$NoteItemsTableReferences),
      NoteItemRow,
      PrefetchHooks Function({bool noteId})
    >;
typedef $$TasksTableCreateCompanionBuilder = TasksCompanion Function({
  required String id,
  required String title,
  required String details,
  required String dueDate,
  Value<int?> dueMinute,
  Value<String?> remind,
  required String repeat,
  Value<int?> repeatEvery,
  Value<int?> repeatDay,
  Value<int?> doneAt,
  Value<int?> amountPaise,
  Value<String?> categoryId,
  Value<String?> expenseId,
  Value<String?> shopKey,
  Value<bool> amountVaries,
  Value<int?> paidPaise,
  Value<String?> earlierPaise,
  Value<String?> repeatOf,
  required int createdAt,
  required int updatedAt,
  Value<int> rowid,
});
typedef $$TasksTableUpdateCompanionBuilder = TasksCompanion Function({
  Value<String> id,
  Value<String> title,
  Value<String> details,
  Value<String> dueDate,
  Value<int?> dueMinute,
  Value<String?> remind,
  Value<String> repeat,
  Value<int?> repeatEvery,
  Value<int?> repeatDay,
  Value<int?> doneAt,
  Value<int?> amountPaise,
  Value<String?> categoryId,
  Value<String?> expenseId,
  Value<String?> shopKey,
  Value<bool> amountVaries,
  Value<int?> paidPaise,
  Value<String?> earlierPaise,
  Value<String?> repeatOf,
  Value<int> createdAt,
  Value<int> updatedAt,
  Value<int> rowid,
});

class $$TasksTableFilterComposer extends Composer<_$AppDatabase, $TasksTable> {
  $$TasksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get details =>
      $composableBuilder(column: $table.details, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get dueDate =>
      $composableBuilder(column: $table.dueDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get dueMinute =>
      $composableBuilder(column: $table.dueMinute, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get remind =>
      $composableBuilder(column: $table.remind, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get repeat =>
      $composableBuilder(column: $table.repeat, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get repeatEvery =>
      $composableBuilder(column: $table.repeatEvery, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get repeatDay =>
      $composableBuilder(column: $table.repeatDay, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get doneAt =>
      $composableBuilder(column: $table.doneAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get amountPaise =>
      $composableBuilder(column: $table.amountPaise, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get categoryId =>
      $composableBuilder(column: $table.categoryId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get expenseId =>
      $composableBuilder(column: $table.expenseId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get shopKey =>
      $composableBuilder(column: $table.shopKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get amountVaries =>
      $composableBuilder(column: $table.amountVaries, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get paidPaise =>
      $composableBuilder(column: $table.paidPaise, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get earlierPaise =>
      $composableBuilder(column: $table.earlierPaise, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get repeatOf =>
      $composableBuilder(column: $table.repeatOf, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$TasksTableOrderingComposer extends Composer<_$AppDatabase, $TasksTable> {
  $$TasksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get details =>
      $composableBuilder(column: $table.details, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get dueDate =>
      $composableBuilder(column: $table.dueDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get dueMinute =>
      $composableBuilder(column: $table.dueMinute, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get remind =>
      $composableBuilder(column: $table.remind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get repeat =>
      $composableBuilder(column: $table.repeat, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get repeatEvery =>
      $composableBuilder(column: $table.repeatEvery, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get repeatDay =>
      $composableBuilder(column: $table.repeatDay, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get doneAt =>
      $composableBuilder(column: $table.doneAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get amountPaise =>
      $composableBuilder(column: $table.amountPaise, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get categoryId =>
      $composableBuilder(column: $table.categoryId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get expenseId =>
      $composableBuilder(column: $table.expenseId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get shopKey =>
      $composableBuilder(column: $table.shopKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get amountVaries =>
      $composableBuilder(column: $table.amountVaries, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get paidPaise =>
      $composableBuilder(column: $table.paidPaise, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get earlierPaise =>
      $composableBuilder(column: $table.earlierPaise, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get repeatOf =>
      $composableBuilder(column: $table.repeatOf, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$TasksTableAnnotationComposer extends Composer<_$AppDatabase, $TasksTable> {
  $$TasksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title => $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get details => $composableBuilder(column: $table.details, builder: (column) => column);

  GeneratedColumn<String> get dueDate => $composableBuilder(column: $table.dueDate, builder: (column) => column);

  GeneratedColumn<int> get dueMinute => $composableBuilder(column: $table.dueMinute, builder: (column) => column);

  GeneratedColumn<String> get remind => $composableBuilder(column: $table.remind, builder: (column) => column);

  GeneratedColumn<String> get repeat => $composableBuilder(column: $table.repeat, builder: (column) => column);

  GeneratedColumn<int> get repeatEvery => $composableBuilder(column: $table.repeatEvery, builder: (column) => column);

  GeneratedColumn<int> get repeatDay => $composableBuilder(column: $table.repeatDay, builder: (column) => column);

  GeneratedColumn<int> get doneAt => $composableBuilder(column: $table.doneAt, builder: (column) => column);

  GeneratedColumn<int> get amountPaise => $composableBuilder(column: $table.amountPaise, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(column: $table.categoryId, builder: (column) => column);

  GeneratedColumn<String> get expenseId => $composableBuilder(column: $table.expenseId, builder: (column) => column);

  GeneratedColumn<String> get shopKey => $composableBuilder(column: $table.shopKey, builder: (column) => column);

  GeneratedColumn<bool> get amountVaries =>
      $composableBuilder(column: $table.amountVaries, builder: (column) => column);

  GeneratedColumn<int> get paidPaise => $composableBuilder(column: $table.paidPaise, builder: (column) => column);

  GeneratedColumn<String> get earlierPaise =>
      $composableBuilder(column: $table.earlierPaise, builder: (column) => column);

  GeneratedColumn<String> get repeatOf => $composableBuilder(column: $table.repeatOf, builder: (column) => column);

  GeneratedColumn<int> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt => $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$TasksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TasksTable,
          TaskRow,
          $$TasksTableFilterComposer,
          $$TasksTableOrderingComposer,
          $$TasksTableAnnotationComposer,
          $$TasksTableCreateCompanionBuilder,
          $$TasksTableUpdateCompanionBuilder,
          (TaskRow, BaseReferences<_$AppDatabase, $TasksTable, TaskRow>),
          TaskRow,
          PrefetchHooks Function()
        > {
  $$TasksTableTableManager(_$AppDatabase db, $TasksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$TasksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$TasksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$TasksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> details = const Value.absent(),
                Value<String> dueDate = const Value.absent(),
                Value<int?> dueMinute = const Value.absent(),
                Value<String?> remind = const Value.absent(),
                Value<String> repeat = const Value.absent(),
                Value<int?> repeatEvery = const Value.absent(),
                Value<int?> repeatDay = const Value.absent(),
                Value<int?> doneAt = const Value.absent(),
                Value<int?> amountPaise = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<String?> expenseId = const Value.absent(),
                Value<String?> shopKey = const Value.absent(),
                Value<bool> amountVaries = const Value.absent(),
                Value<int?> paidPaise = const Value.absent(),
                Value<String?> earlierPaise = const Value.absent(),
                Value<String?> repeatOf = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TasksCompanion(
                id: id,
                title: title,
                details: details,
                dueDate: dueDate,
                dueMinute: dueMinute,
                remind: remind,
                repeat: repeat,
                repeatEvery: repeatEvery,
                repeatDay: repeatDay,
                doneAt: doneAt,
                amountPaise: amountPaise,
                categoryId: categoryId,
                expenseId: expenseId,
                shopKey: shopKey,
                amountVaries: amountVaries,
                paidPaise: paidPaise,
                earlierPaise: earlierPaise,
                repeatOf: repeatOf,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String title,
                required String details,
                required String dueDate,
                Value<int?> dueMinute = const Value.absent(),
                Value<String?> remind = const Value.absent(),
                required String repeat,
                Value<int?> repeatEvery = const Value.absent(),
                Value<int?> repeatDay = const Value.absent(),
                Value<int?> doneAt = const Value.absent(),
                Value<int?> amountPaise = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<String?> expenseId = const Value.absent(),
                Value<String?> shopKey = const Value.absent(),
                Value<bool> amountVaries = const Value.absent(),
                Value<int?> paidPaise = const Value.absent(),
                Value<String?> earlierPaise = const Value.absent(),
                Value<String?> repeatOf = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => TasksCompanion.insert(
                id: id,
                title: title,
                details: details,
                dueDate: dueDate,
                dueMinute: dueMinute,
                remind: remind,
                repeat: repeat,
                repeatEvery: repeatEvery,
                repeatDay: repeatDay,
                doneAt: doneAt,
                amountPaise: amountPaise,
                categoryId: categoryId,
                expenseId: expenseId,
                shopKey: shopKey,
                amountVaries: amountVaries,
                paidPaise: paidPaise,
                earlierPaise: earlierPaise,
                repeatOf: repeatOf,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TasksTable, TaskRow>(table),
                  BaseReferences<_$AppDatabase, $TasksTable, TaskRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TasksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TasksTable,
      TaskRow,
      $$TasksTableFilterComposer,
      $$TasksTableOrderingComposer,
      $$TasksTableAnnotationComposer,
      $$TasksTableCreateCompanionBuilder,
      $$TasksTableUpdateCompanionBuilder,
      (TaskRow, BaseReferences<_$AppDatabase, $TasksTable, TaskRow>),
      TaskRow,
      PrefetchHooks Function()
    >;
typedef $$PaymentRefusalsTableCreateCompanionBuilder = PaymentRefusalsCompanion Function({
  required String expenseId,
  required int createdAt,
  Value<int> rowid,
});
typedef $$PaymentRefusalsTableUpdateCompanionBuilder = PaymentRefusalsCompanion Function({
  Value<String> expenseId,
  Value<int> createdAt,
  Value<int> rowid,
});

class $$PaymentRefusalsTableFilterComposer extends Composer<_$AppDatabase, $PaymentRefusalsTable> {
  $$PaymentRefusalsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get expenseId =>
      $composableBuilder(column: $table.expenseId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));
}

class $$PaymentRefusalsTableOrderingComposer extends Composer<_$AppDatabase, $PaymentRefusalsTable> {
  $$PaymentRefusalsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get expenseId =>
      $composableBuilder(column: $table.expenseId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$PaymentRefusalsTableAnnotationComposer extends Composer<_$AppDatabase, $PaymentRefusalsTable> {
  $$PaymentRefusalsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get expenseId => $composableBuilder(column: $table.expenseId, builder: (column) => column);

  GeneratedColumn<int> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$PaymentRefusalsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PaymentRefusalsTable,
          PaymentRefusal,
          $$PaymentRefusalsTableFilterComposer,
          $$PaymentRefusalsTableOrderingComposer,
          $$PaymentRefusalsTableAnnotationComposer,
          $$PaymentRefusalsTableCreateCompanionBuilder,
          $$PaymentRefusalsTableUpdateCompanionBuilder,
          (PaymentRefusal, BaseReferences<_$AppDatabase, $PaymentRefusalsTable, PaymentRefusal>),
          PaymentRefusal,
          PrefetchHooks Function()
        > {
  $$PaymentRefusalsTableTableManager(_$AppDatabase db, $PaymentRefusalsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$PaymentRefusalsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$PaymentRefusalsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$PaymentRefusalsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> expenseId = const Value.absent(),
            Value<int> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => PaymentRefusalsCompanion(expenseId: expenseId, createdAt: createdAt, rowid: rowid),
          createCompanionCallback: ({
            required String expenseId,
            required int createdAt,
            Value<int> rowid = const Value.absent(),
          }) => PaymentRefusalsCompanion.insert(expenseId: expenseId, createdAt: createdAt, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PaymentRefusalsTable, PaymentRefusal>(table),
                  BaseReferences<_$AppDatabase, $PaymentRefusalsTable, PaymentRefusal>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PaymentRefusalsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PaymentRefusalsTable,
      PaymentRefusal,
      $$PaymentRefusalsTableFilterComposer,
      $$PaymentRefusalsTableOrderingComposer,
      $$PaymentRefusalsTableAnnotationComposer,
      $$PaymentRefusalsTableCreateCompanionBuilder,
      $$PaymentRefusalsTableUpdateCompanionBuilder,
      (PaymentRefusal, BaseReferences<_$AppDatabase, $PaymentRefusalsTable, PaymentRefusal>),
      PaymentRefusal,
      PrefetchHooks Function()
    >;
typedef $$BankDebitsTableCreateCompanionBuilder = BankDebitsCompanion Function({
  required String id,
  required String name,
  required String shopKey,
  required int amountPaise,
  required String dueDate,
  Value<String?> cardCode,
  Value<String?> cardLast4,
  Value<String?> reference,
  Value<String?> taskId,
  required int toldAt,
  Value<int> rowid,
});
typedef $$BankDebitsTableUpdateCompanionBuilder = BankDebitsCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String> shopKey,
  Value<int> amountPaise,
  Value<String> dueDate,
  Value<String?> cardCode,
  Value<String?> cardLast4,
  Value<String?> reference,
  Value<String?> taskId,
  Value<int> toldAt,
  Value<int> rowid,
});

class $$BankDebitsTableFilterComposer extends Composer<_$AppDatabase, $BankDebitsTable> {
  $$BankDebitsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get shopKey =>
      $composableBuilder(column: $table.shopKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get amountPaise =>
      $composableBuilder(column: $table.amountPaise, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get dueDate =>
      $composableBuilder(column: $table.dueDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get cardCode =>
      $composableBuilder(column: $table.cardCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get cardLast4 =>
      $composableBuilder(column: $table.cardLast4, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get reference =>
      $composableBuilder(column: $table.reference, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get taskId =>
      $composableBuilder(column: $table.taskId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get toldAt =>
      $composableBuilder(column: $table.toldAt, builder: (column) => ColumnFilters(column));
}

class $$BankDebitsTableOrderingComposer extends Composer<_$AppDatabase, $BankDebitsTable> {
  $$BankDebitsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get shopKey =>
      $composableBuilder(column: $table.shopKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get amountPaise =>
      $composableBuilder(column: $table.amountPaise, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get dueDate =>
      $composableBuilder(column: $table.dueDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get cardCode =>
      $composableBuilder(column: $table.cardCode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get cardLast4 =>
      $composableBuilder(column: $table.cardLast4, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get reference =>
      $composableBuilder(column: $table.reference, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get taskId =>
      $composableBuilder(column: $table.taskId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get toldAt =>
      $composableBuilder(column: $table.toldAt, builder: (column) => ColumnOrderings(column));
}

class $$BankDebitsTableAnnotationComposer extends Composer<_$AppDatabase, $BankDebitsTable> {
  $$BankDebitsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get shopKey => $composableBuilder(column: $table.shopKey, builder: (column) => column);

  GeneratedColumn<int> get amountPaise => $composableBuilder(column: $table.amountPaise, builder: (column) => column);

  GeneratedColumn<String> get dueDate => $composableBuilder(column: $table.dueDate, builder: (column) => column);

  GeneratedColumn<String> get cardCode => $composableBuilder(column: $table.cardCode, builder: (column) => column);

  GeneratedColumn<String> get cardLast4 => $composableBuilder(column: $table.cardLast4, builder: (column) => column);

  GeneratedColumn<String> get reference => $composableBuilder(column: $table.reference, builder: (column) => column);

  GeneratedColumn<String> get taskId => $composableBuilder(column: $table.taskId, builder: (column) => column);

  GeneratedColumn<int> get toldAt => $composableBuilder(column: $table.toldAt, builder: (column) => column);
}

class $$BankDebitsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BankDebitsTable,
          BankDebitRow,
          $$BankDebitsTableFilterComposer,
          $$BankDebitsTableOrderingComposer,
          $$BankDebitsTableAnnotationComposer,
          $$BankDebitsTableCreateCompanionBuilder,
          $$BankDebitsTableUpdateCompanionBuilder,
          (BankDebitRow, BaseReferences<_$AppDatabase, $BankDebitsTable, BankDebitRow>),
          BankDebitRow,
          PrefetchHooks Function()
        > {
  $$BankDebitsTableTableManager(_$AppDatabase db, $BankDebitsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$BankDebitsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$BankDebitsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$BankDebitsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> shopKey = const Value.absent(),
                Value<int> amountPaise = const Value.absent(),
                Value<String> dueDate = const Value.absent(),
                Value<String?> cardCode = const Value.absent(),
                Value<String?> cardLast4 = const Value.absent(),
                Value<String?> reference = const Value.absent(),
                Value<String?> taskId = const Value.absent(),
                Value<int> toldAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BankDebitsCompanion(
                id: id,
                name: name,
                shopKey: shopKey,
                amountPaise: amountPaise,
                dueDate: dueDate,
                cardCode: cardCode,
                cardLast4: cardLast4,
                reference: reference,
                taskId: taskId,
                toldAt: toldAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String shopKey,
                required int amountPaise,
                required String dueDate,
                Value<String?> cardCode = const Value.absent(),
                Value<String?> cardLast4 = const Value.absent(),
                Value<String?> reference = const Value.absent(),
                Value<String?> taskId = const Value.absent(),
                required int toldAt,
                Value<int> rowid = const Value.absent(),
              }) => BankDebitsCompanion.insert(
                id: id,
                name: name,
                shopKey: shopKey,
                amountPaise: amountPaise,
                dueDate: dueDate,
                cardCode: cardCode,
                cardLast4: cardLast4,
                reference: reference,
                taskId: taskId,
                toldAt: toldAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BankDebitsTable, BankDebitRow>(table),
                  BaseReferences<_$AppDatabase, $BankDebitsTable, BankDebitRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BankDebitsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BankDebitsTable,
      BankDebitRow,
      $$BankDebitsTableFilterComposer,
      $$BankDebitsTableOrderingComposer,
      $$BankDebitsTableAnnotationComposer,
      $$BankDebitsTableCreateCompanionBuilder,
      $$BankDebitsTableUpdateCompanionBuilder,
      (BankDebitRow, BaseReferences<_$AppDatabase, $BankDebitsTable, BankDebitRow>),
      BankDebitRow,
      PrefetchHooks Function()
    >;
typedef $$RepeatAnswersTableCreateCompanionBuilder = RepeatAnswersCompanion Function({
  required String shopKey,
  Value<int?> answeredAt,
  required bool never,
  Value<int> rowid,
});
typedef $$RepeatAnswersTableUpdateCompanionBuilder = RepeatAnswersCompanion Function({
  Value<String> shopKey,
  Value<int?> answeredAt,
  Value<bool> never,
  Value<int> rowid,
});

class $$RepeatAnswersTableFilterComposer extends Composer<_$AppDatabase, $RepeatAnswersTable> {
  $$RepeatAnswersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get shopKey =>
      $composableBuilder(column: $table.shopKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get answeredAt =>
      $composableBuilder(column: $table.answeredAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get never => $composableBuilder(column: $table.never, builder: (column) => ColumnFilters(column));
}

class $$RepeatAnswersTableOrderingComposer extends Composer<_$AppDatabase, $RepeatAnswersTable> {
  $$RepeatAnswersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get shopKey =>
      $composableBuilder(column: $table.shopKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get answeredAt =>
      $composableBuilder(column: $table.answeredAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get never =>
      $composableBuilder(column: $table.never, builder: (column) => ColumnOrderings(column));
}

class $$RepeatAnswersTableAnnotationComposer extends Composer<_$AppDatabase, $RepeatAnswersTable> {
  $$RepeatAnswersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get shopKey => $composableBuilder(column: $table.shopKey, builder: (column) => column);

  GeneratedColumn<int> get answeredAt => $composableBuilder(column: $table.answeredAt, builder: (column) => column);

  GeneratedColumn<bool> get never => $composableBuilder(column: $table.never, builder: (column) => column);
}

class $$RepeatAnswersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RepeatAnswersTable,
          RepeatAnswerRow,
          $$RepeatAnswersTableFilterComposer,
          $$RepeatAnswersTableOrderingComposer,
          $$RepeatAnswersTableAnnotationComposer,
          $$RepeatAnswersTableCreateCompanionBuilder,
          $$RepeatAnswersTableUpdateCompanionBuilder,
          (RepeatAnswerRow, BaseReferences<_$AppDatabase, $RepeatAnswersTable, RepeatAnswerRow>),
          RepeatAnswerRow,
          PrefetchHooks Function()
        > {
  $$RepeatAnswersTableTableManager(_$AppDatabase db, $RepeatAnswersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$RepeatAnswersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$RepeatAnswersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$RepeatAnswersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> shopKey = const Value.absent(),
            Value<int?> answeredAt = const Value.absent(),
            Value<bool> never = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => RepeatAnswersCompanion(shopKey: shopKey, answeredAt: answeredAt, never: never, rowid: rowid),
          createCompanionCallback: ({
            required String shopKey,
            Value<int?> answeredAt = const Value.absent(),
            required bool never,
            Value<int> rowid = const Value.absent(),
          }) => RepeatAnswersCompanion.insert(shopKey: shopKey, answeredAt: answeredAt, never: never, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RepeatAnswersTable, RepeatAnswerRow>(table),
                  BaseReferences<_$AppDatabase, $RepeatAnswersTable, RepeatAnswerRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RepeatAnswersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RepeatAnswersTable,
      RepeatAnswerRow,
      $$RepeatAnswersTableFilterComposer,
      $$RepeatAnswersTableOrderingComposer,
      $$RepeatAnswersTableAnnotationComposer,
      $$RepeatAnswersTableCreateCompanionBuilder,
      $$RepeatAnswersTableUpdateCompanionBuilder,
      (RepeatAnswerRow, BaseReferences<_$AppDatabase, $RepeatAnswersTable, RepeatAnswerRow>),
      RepeatAnswerRow,
      PrefetchHooks Function()
    >;
typedef $$VaultCategoriesTableCreateCompanionBuilder = VaultCategoriesCompanion Function({
  required String id,
  required String name,
  required int colour,
  required String icon,
  required bool builtIn,
  required int position,
  required int createdAt,
  Value<int> rowid,
});
typedef $$VaultCategoriesTableUpdateCompanionBuilder = VaultCategoriesCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<int> colour,
  Value<String> icon,
  Value<bool> builtIn,
  Value<int> position,
  Value<int> createdAt,
  Value<int> rowid,
});

final class $$VaultCategoriesTableReferences
    extends BaseReferences<_$AppDatabase, $VaultCategoriesTable, VaultCategoryRow> {
  $$VaultCategoriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$VaultDocumentsTable, List<VaultDocumentRow>> _vaultDocumentsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.vaultDocuments, aliasName: 'vault_categories__id__vault_documents__category_id');

  $$VaultDocumentsTableProcessedTableManager get vaultDocumentsRefs {
    final manager = $$VaultDocumentsTableTableManager(
      $_db,
      $_db.vaultDocuments,
    ).filter((f) => f.categoryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_vaultDocumentsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$VaultCategoriesTableFilterComposer extends Composer<_$AppDatabase, $VaultCategoriesTable> {
  $$VaultCategoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get colour =>
      $composableBuilder(column: $table.colour, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get icon => $composableBuilder(column: $table.icon, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get builtIn =>
      $composableBuilder(column: $table.builtIn, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  Expression<bool> vaultDocumentsRefs(Expression<bool> Function($$VaultDocumentsTableFilterComposer f) f) {
    final $$VaultDocumentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.vaultDocuments,
      getReferencedColumn: (t) => t.categoryId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$VaultDocumentsTableFilterComposer(
            $db: $db,
            $table: $db.vaultDocuments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$VaultCategoriesTableOrderingComposer extends Composer<_$AppDatabase, $VaultCategoriesTable> {
  $$VaultCategoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get colour =>
      $composableBuilder(column: $table.colour, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get builtIn =>
      $composableBuilder(column: $table.builtIn, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$VaultCategoriesTableAnnotationComposer extends Composer<_$AppDatabase, $VaultCategoriesTable> {
  $$VaultCategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get colour => $composableBuilder(column: $table.colour, builder: (column) => column);

  GeneratedColumn<String> get icon => $composableBuilder(column: $table.icon, builder: (column) => column);

  GeneratedColumn<bool> get builtIn => $composableBuilder(column: $table.builtIn, builder: (column) => column);

  GeneratedColumn<int> get position => $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<int> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> vaultDocumentsRefs<T extends Object>(
    Expression<T> Function($$VaultDocumentsTableAnnotationComposer a) f,
  ) {
    final $$VaultDocumentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.vaultDocuments,
      getReferencedColumn: (t) => t.categoryId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$VaultDocumentsTableAnnotationComposer(
            $db: $db,
            $table: $db.vaultDocuments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$VaultCategoriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $VaultCategoriesTable,
          VaultCategoryRow,
          $$VaultCategoriesTableFilterComposer,
          $$VaultCategoriesTableOrderingComposer,
          $$VaultCategoriesTableAnnotationComposer,
          $$VaultCategoriesTableCreateCompanionBuilder,
          $$VaultCategoriesTableUpdateCompanionBuilder,
          (VaultCategoryRow, $$VaultCategoriesTableReferences),
          VaultCategoryRow,
          PrefetchHooks Function({bool vaultDocumentsRefs})
        > {
  $$VaultCategoriesTableTableManager(_$AppDatabase db, $VaultCategoriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$VaultCategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$VaultCategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$VaultCategoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> colour = const Value.absent(),
                Value<String> icon = const Value.absent(),
                Value<bool> builtIn = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VaultCategoriesCompanion(
                id: id,
                name: name,
                colour: colour,
                icon: icon,
                builtIn: builtIn,
                position: position,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required int colour,
                required String icon,
                required bool builtIn,
                required int position,
                required int createdAt,
                Value<int> rowid = const Value.absent(),
              }) => VaultCategoriesCompanion.insert(
                id: id,
                name: name,
                colour: colour,
                icon: icon,
                builtIn: builtIn,
                position: position,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$VaultCategoriesTable, VaultCategoryRow>(table),
                  $$VaultCategoriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({vaultDocumentsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (vaultDocumentsRefs) db.vaultDocuments],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (vaultDocumentsRefs)
                    await $_getPrefetchedDataByColumns<
                      VaultCategoryRow,
                      $VaultCategoriesTable,
                      VaultDocumentRow,
                      $VaultDocumentsTable
                    >(
                      currentTable: table,
                      referencedTable: $$VaultCategoriesTableReferences._vaultDocumentsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$VaultCategoriesTableReferences(db, table, p0).vaultDocumentsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'category_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$VaultCategoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $VaultCategoriesTable,
      VaultCategoryRow,
      $$VaultCategoriesTableFilterComposer,
      $$VaultCategoriesTableOrderingComposer,
      $$VaultCategoriesTableAnnotationComposer,
      $$VaultCategoriesTableCreateCompanionBuilder,
      $$VaultCategoriesTableUpdateCompanionBuilder,
      (VaultCategoryRow, $$VaultCategoriesTableReferences),
      VaultCategoryRow,
      PrefetchHooks Function({bool vaultDocumentsRefs})
    >;
typedef $$VaultDocumentsTableCreateCompanionBuilder = VaultDocumentsCompanion Function({
  required String id,
  required String name,
  required String categoryId,
  required String fileId,
  required String kind,
  required int pages,
  required int bytes,
  Value<String?> expiresOn,
  required int createdAt,
  required int updatedAt,
  Value<int> rowid,
});
typedef $$VaultDocumentsTableUpdateCompanionBuilder = VaultDocumentsCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String> categoryId,
  Value<String> fileId,
  Value<String> kind,
  Value<int> pages,
  Value<int> bytes,
  Value<String?> expiresOn,
  Value<int> createdAt,
  Value<int> updatedAt,
  Value<int> rowid,
});

final class $$VaultDocumentsTableReferences
    extends BaseReferences<_$AppDatabase, $VaultDocumentsTable, VaultDocumentRow> {
  $$VaultDocumentsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $VaultCategoriesTable _categoryIdTable(_$AppDatabase db) =>
      db.vaultCategories.createAlias('vault_documents__category_id__vault_categories__id');

  $$VaultCategoriesTableProcessedTableManager get categoryId {
    final $_column = $_itemColumn<String>('category_id')!;

    final manager = $$VaultCategoriesTableTableManager(
      $_db,
      $_db.vaultCategories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$VaultDocumentsTableFilterComposer extends Composer<_$AppDatabase, $VaultDocumentsTable> {
  $$VaultDocumentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get fileId =>
      $composableBuilder(column: $table.fileId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get pages => $composableBuilder(column: $table.pages, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get bytes => $composableBuilder(column: $table.bytes, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get expiresOn =>
      $composableBuilder(column: $table.expiresOn, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  $$VaultCategoriesTableFilterComposer get categoryId {
    final $$VaultCategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.vaultCategories,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$VaultCategoriesTableFilterComposer(
            $db: $db,
            $table: $db.vaultCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$VaultDocumentsTableOrderingComposer extends Composer<_$AppDatabase, $VaultDocumentsTable> {
  $$VaultDocumentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get fileId =>
      $composableBuilder(column: $table.fileId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get pages =>
      $composableBuilder(column: $table.pages, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get bytes =>
      $composableBuilder(column: $table.bytes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get expiresOn =>
      $composableBuilder(column: $table.expiresOn, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  $$VaultCategoriesTableOrderingComposer get categoryId {
    final $$VaultCategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.vaultCategories,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$VaultCategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.vaultCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$VaultDocumentsTableAnnotationComposer extends Composer<_$AppDatabase, $VaultDocumentsTable> {
  $$VaultDocumentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get fileId => $composableBuilder(column: $table.fileId, builder: (column) => column);

  GeneratedColumn<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get pages => $composableBuilder(column: $table.pages, builder: (column) => column);

  GeneratedColumn<int> get bytes => $composableBuilder(column: $table.bytes, builder: (column) => column);

  GeneratedColumn<String> get expiresOn => $composableBuilder(column: $table.expiresOn, builder: (column) => column);

  GeneratedColumn<int> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt => $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$VaultCategoriesTableAnnotationComposer get categoryId {
    final $$VaultCategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.vaultCategories,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$VaultCategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.vaultCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$VaultDocumentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $VaultDocumentsTable,
          VaultDocumentRow,
          $$VaultDocumentsTableFilterComposer,
          $$VaultDocumentsTableOrderingComposer,
          $$VaultDocumentsTableAnnotationComposer,
          $$VaultDocumentsTableCreateCompanionBuilder,
          $$VaultDocumentsTableUpdateCompanionBuilder,
          (VaultDocumentRow, $$VaultDocumentsTableReferences),
          VaultDocumentRow,
          PrefetchHooks Function({bool categoryId})
        > {
  $$VaultDocumentsTableTableManager(_$AppDatabase db, $VaultDocumentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$VaultDocumentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$VaultDocumentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$VaultDocumentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> categoryId = const Value.absent(),
                Value<String> fileId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<int> pages = const Value.absent(),
                Value<int> bytes = const Value.absent(),
                Value<String?> expiresOn = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VaultDocumentsCompanion(
                id: id,
                name: name,
                categoryId: categoryId,
                fileId: fileId,
                kind: kind,
                pages: pages,
                bytes: bytes,
                expiresOn: expiresOn,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String categoryId,
                required String fileId,
                required String kind,
                required int pages,
                required int bytes,
                Value<String?> expiresOn = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => VaultDocumentsCompanion.insert(
                id: id,
                name: name,
                categoryId: categoryId,
                fileId: fileId,
                kind: kind,
                pages: pages,
                bytes: bytes,
                expiresOn: expiresOn,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$VaultDocumentsTable, VaultDocumentRow>(table),
                  $$VaultDocumentsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({categoryId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (categoryId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.categoryId,
                        referencedTable: $$VaultDocumentsTableReferences._categoryIdTable(db),
                        referencedColumn: $$VaultDocumentsTableReferences._categoryIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$VaultDocumentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $VaultDocumentsTable,
      VaultDocumentRow,
      $$VaultDocumentsTableFilterComposer,
      $$VaultDocumentsTableOrderingComposer,
      $$VaultDocumentsTableAnnotationComposer,
      $$VaultDocumentsTableCreateCompanionBuilder,
      $$VaultDocumentsTableUpdateCompanionBuilder,
      (VaultDocumentRow, $$VaultDocumentsTableReferences),
      VaultDocumentRow,
      PrefetchHooks Function({bool categoryId})
    >;
typedef $$UsageDaysTableCreateCompanionBuilder = UsageDaysCompanion Function({
  required String day,
  required String hours,
  required int unlocks,
  required int savedAt,
  Value<int> rowid,
});
typedef $$UsageDaysTableUpdateCompanionBuilder = UsageDaysCompanion Function({
  Value<String> day,
  Value<String> hours,
  Value<int> unlocks,
  Value<int> savedAt,
  Value<int> rowid,
});

final class $$UsageDaysTableReferences extends BaseReferences<_$AppDatabase, $UsageDaysTable, UsageDayRow> {
  $$UsageDaysTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$UsageAppDaysTable, List<UsageAppDayRow>> _usageAppDaysRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.usageAppDays, aliasName: 'usage_days__day__usage_app_days__day');

  $$UsageAppDaysTableProcessedTableManager get usageAppDaysRefs {
    final manager = $$UsageAppDaysTableTableManager(
      $_db,
      $_db.usageAppDays,
    ).filter((f) => f.day.day.sqlEquals($_itemColumn<String>('day')!));

    final cache = $_typedResult.readTableOrNull(_usageAppDaysRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$UsageDaysTableFilterComposer extends Composer<_$AppDatabase, $UsageDaysTable> {
  $$UsageDaysTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get day => $composableBuilder(column: $table.day, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get hours =>
      $composableBuilder(column: $table.hours, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get unlocks =>
      $composableBuilder(column: $table.unlocks, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get savedAt =>
      $composableBuilder(column: $table.savedAt, builder: (column) => ColumnFilters(column));

  Expression<bool> usageAppDaysRefs(Expression<bool> Function($$UsageAppDaysTableFilterComposer f) f) {
    final $$UsageAppDaysTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.day,
      referencedTable: $db.usageAppDays,
      getReferencedColumn: (t) => t.day,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$UsageAppDaysTableFilterComposer(
            $db: $db,
            $table: $db.usageAppDays,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$UsageDaysTableOrderingComposer extends Composer<_$AppDatabase, $UsageDaysTable> {
  $$UsageDaysTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get day =>
      $composableBuilder(column: $table.day, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get hours =>
      $composableBuilder(column: $table.hours, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get unlocks =>
      $composableBuilder(column: $table.unlocks, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get savedAt =>
      $composableBuilder(column: $table.savedAt, builder: (column) => ColumnOrderings(column));
}

class $$UsageDaysTableAnnotationComposer extends Composer<_$AppDatabase, $UsageDaysTable> {
  $$UsageDaysTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get day => $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<String> get hours => $composableBuilder(column: $table.hours, builder: (column) => column);

  GeneratedColumn<int> get unlocks => $composableBuilder(column: $table.unlocks, builder: (column) => column);

  GeneratedColumn<int> get savedAt => $composableBuilder(column: $table.savedAt, builder: (column) => column);

  Expression<T> usageAppDaysRefs<T extends Object>(Expression<T> Function($$UsageAppDaysTableAnnotationComposer a) f) {
    final $$UsageAppDaysTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.day,
      referencedTable: $db.usageAppDays,
      getReferencedColumn: (t) => t.day,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$UsageAppDaysTableAnnotationComposer(
            $db: $db,
            $table: $db.usageAppDays,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$UsageDaysTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $UsageDaysTable,
          UsageDayRow,
          $$UsageDaysTableFilterComposer,
          $$UsageDaysTableOrderingComposer,
          $$UsageDaysTableAnnotationComposer,
          $$UsageDaysTableCreateCompanionBuilder,
          $$UsageDaysTableUpdateCompanionBuilder,
          (UsageDayRow, $$UsageDaysTableReferences),
          UsageDayRow,
          PrefetchHooks Function({bool usageAppDaysRefs})
        > {
  $$UsageDaysTableTableManager(_$AppDatabase db, $UsageDaysTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$UsageDaysTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$UsageDaysTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$UsageDaysTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> day = const Value.absent(),
            Value<String> hours = const Value.absent(),
            Value<int> unlocks = const Value.absent(),
            Value<int> savedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => UsageDaysCompanion(day: day, hours: hours, unlocks: unlocks, savedAt: savedAt, rowid: rowid),
          createCompanionCallback: ({
            required String day,
            required String hours,
            required int unlocks,
            required int savedAt,
            Value<int> rowid = const Value.absent(),
          }) => UsageDaysCompanion.insert(day: day, hours: hours, unlocks: unlocks, savedAt: savedAt, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable<$UsageDaysTable, UsageDayRow>(table), $$UsageDaysTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: ({usageAppDaysRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (usageAppDaysRefs) db.usageAppDays],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (usageAppDaysRefs)
                    await $_getPrefetchedDataByColumns<
                      UsageDayRow,
                      $UsageDaysTable,
                      UsageAppDayRow,
                      $UsageAppDaysTable
                    >(
                      currentTable: table,
                      referencedTable: $$UsageDaysTableReferences._usageAppDaysRefsTable(db),
                      managerFromTypedResult: (p0) => $$UsageDaysTableReferences(db, table, p0).usageAppDaysRefs,
                      currentColumn: 'day',
                      referencedColumn: 'day',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$UsageDaysTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $UsageDaysTable,
      UsageDayRow,
      $$UsageDaysTableFilterComposer,
      $$UsageDaysTableOrderingComposer,
      $$UsageDaysTableAnnotationComposer,
      $$UsageDaysTableCreateCompanionBuilder,
      $$UsageDaysTableUpdateCompanionBuilder,
      (UsageDayRow, $$UsageDaysTableReferences),
      UsageDayRow,
      PrefetchHooks Function({bool usageAppDaysRefs})
    >;
typedef $$UsageAppDaysTableCreateCompanionBuilder = UsageAppDaysCompanion Function({
  required String day,
  required String packageName,
  required int millis,
  required int opens,
  Value<int> rowid,
});
typedef $$UsageAppDaysTableUpdateCompanionBuilder = UsageAppDaysCompanion Function({
  Value<String> day,
  Value<String> packageName,
  Value<int> millis,
  Value<int> opens,
  Value<int> rowid,
});

final class $$UsageAppDaysTableReferences extends BaseReferences<_$AppDatabase, $UsageAppDaysTable, UsageAppDayRow> {
  $$UsageAppDaysTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $UsageDaysTable _dayTable(_$AppDatabase db) =>
      db.usageDays.createAlias('usage_app_days__day__usage_days__day');

  $$UsageDaysTableProcessedTableManager get day {
    final $_column = $_itemColumn<String>('day')!;

    final manager = $$UsageDaysTableTableManager($_db, $_db.usageDays).filter((f) => f.day.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_dayTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$UsageAppDaysTableFilterComposer extends Composer<_$AppDatabase, $UsageAppDaysTable> {
  $$UsageAppDaysTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get packageName =>
      $composableBuilder(column: $table.packageName, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get millis =>
      $composableBuilder(column: $table.millis, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get opens => $composableBuilder(column: $table.opens, builder: (column) => ColumnFilters(column));

  $$UsageDaysTableFilterComposer get day {
    final $$UsageDaysTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.day,
      referencedTable: $db.usageDays,
      getReferencedColumn: (t) => t.day,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$UsageDaysTableFilterComposer(
            $db: $db,
            $table: $db.usageDays,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$UsageAppDaysTableOrderingComposer extends Composer<_$AppDatabase, $UsageAppDaysTable> {
  $$UsageAppDaysTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get packageName =>
      $composableBuilder(column: $table.packageName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get millis =>
      $composableBuilder(column: $table.millis, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get opens =>
      $composableBuilder(column: $table.opens, builder: (column) => ColumnOrderings(column));

  $$UsageDaysTableOrderingComposer get day {
    final $$UsageDaysTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.day,
      referencedTable: $db.usageDays,
      getReferencedColumn: (t) => t.day,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$UsageDaysTableOrderingComposer(
            $db: $db,
            $table: $db.usageDays,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$UsageAppDaysTableAnnotationComposer extends Composer<_$AppDatabase, $UsageAppDaysTable> {
  $$UsageAppDaysTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get packageName =>
      $composableBuilder(column: $table.packageName, builder: (column) => column);

  GeneratedColumn<int> get millis => $composableBuilder(column: $table.millis, builder: (column) => column);

  GeneratedColumn<int> get opens => $composableBuilder(column: $table.opens, builder: (column) => column);

  $$UsageDaysTableAnnotationComposer get day {
    final $$UsageDaysTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.day,
      referencedTable: $db.usageDays,
      getReferencedColumn: (t) => t.day,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$UsageDaysTableAnnotationComposer(
            $db: $db,
            $table: $db.usageDays,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$UsageAppDaysTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $UsageAppDaysTable,
          UsageAppDayRow,
          $$UsageAppDaysTableFilterComposer,
          $$UsageAppDaysTableOrderingComposer,
          $$UsageAppDaysTableAnnotationComposer,
          $$UsageAppDaysTableCreateCompanionBuilder,
          $$UsageAppDaysTableUpdateCompanionBuilder,
          (UsageAppDayRow, $$UsageAppDaysTableReferences),
          UsageAppDayRow,
          PrefetchHooks Function({bool day})
        > {
  $$UsageAppDaysTableTableManager(_$AppDatabase db, $UsageAppDaysTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$UsageAppDaysTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$UsageAppDaysTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$UsageAppDaysTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> day = const Value.absent(),
            Value<String> packageName = const Value.absent(),
            Value<int> millis = const Value.absent(),
            Value<int> opens = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => UsageAppDaysCompanion(day: day, packageName: packageName, millis: millis, opens: opens, rowid: rowid),
          createCompanionCallback:
              ({
                required String day,
                required String packageName,
                required int millis,
                required int opens,
                Value<int> rowid = const Value.absent(),
              }) => UsageAppDaysCompanion.insert(
                day: day,
                packageName: packageName,
                millis: millis,
                opens: opens,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UsageAppDaysTable, UsageAppDayRow>(table),
                  $$UsageAppDaysTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({day = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (day) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.day,
                        referencedTable: $$UsageAppDaysTableReferences._dayTable(db),
                        referencedColumn: $$UsageAppDaysTableReferences._dayTable(db).day,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$UsageAppDaysTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $UsageAppDaysTable,
      UsageAppDayRow,
      $$UsageAppDaysTableFilterComposer,
      $$UsageAppDaysTableOrderingComposer,
      $$UsageAppDaysTableAnnotationComposer,
      $$UsageAppDaysTableCreateCompanionBuilder,
      $$UsageAppDaysTableUpdateCompanionBuilder,
      (UsageAppDayRow, $$UsageAppDaysTableReferences),
      UsageAppDayRow,
      PrefetchHooks Function({bool day})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$JobCheckpointsTableTableManager get jobCheckpoints => $$JobCheckpointsTableTableManager(_db, _db.jobCheckpoints);
  $$AppSettingsTableTableManager get appSettings => $$AppSettingsTableTableManager(_db, _db.appSettings);
  $$AccountsTableTableManager get accounts => $$AccountsTableTableManager(_db, _db.accounts);
  $$OwnUpiIdsTableTableManager get ownUpiIds => $$OwnUpiIdsTableTableManager(_db, _db.ownUpiIds);
  $$CategoriesTableTableManager get categories => $$CategoriesTableTableManager(_db, _db.categories);
  $$LedgerTransactionsTableTableManager get ledgerTransactions =>
      $$LedgerTransactionsTableTableManager(_db, _db.ledgerTransactions);
  $$PeopleTableTableManager get people => $$PeopleTableTableManager(_db, _db.people);
  $$LoansTableTableManager get loans => $$LoansTableTableManager(_db, _db.loans);
  $$PostingsTableTableManager get postings => $$PostingsTableTableManager(_db, _db.postings);
  $$TransactionRevisionsTableTableManager get transactionRevisions =>
      $$TransactionRevisionsTableTableManager(_db, _db.transactionRevisions);
  $$BalanceCheckpointsTableTableManager get balanceCheckpoints =>
      $$BalanceCheckpointsTableTableManager(_db, _db.balanceCheckpoints);
  $$BackupConfigsTableTableManager get backupConfigs => $$BackupConfigsTableTableManager(_db, _db.backupConfigs);
  $$BackupRunsTableTableManager get backupRuns => $$BackupRunsTableTableManager(_db, _db.backupRuns);
  $$CaptureDraftsTableTableManager get captureDrafts => $$CaptureDraftsTableTableManager(_db, _db.captureDrafts);
  $$TransactionSourcesTableTableManager get transactionSources =>
      $$TransactionSourcesTableTableManager(_db, _db.transactionSources);
  $$MerchantMemoryTableTableManager get merchantMemory => $$MerchantMemoryTableTableManager(_db, _db.merchantMemory);
  $$SplitPairsTableTableManager get splitPairs => $$SplitPairsTableTableManager(_db, _db.splitPairs);
  $$IgnoredPatternsTableTableManager get ignoredPatterns =>
      $$IgnoredPatternsTableTableManager(_db, _db.ignoredPatterns);
  $$TripsTableTableManager get trips => $$TripsTableTableManager(_db, _db.trips);
  $$TicketDraftsTableTableManager get ticketDrafts => $$TicketDraftsTableTableManager(_db, _db.ticketDrafts);
  $$ShowsTableTableManager get shows => $$ShowsTableTableManager(_db, _db.shows);
  $$NotesTableTableManager get notes => $$NotesTableTableManager(_db, _db.notes);
  $$NoteItemsTableTableManager get noteItems => $$NoteItemsTableTableManager(_db, _db.noteItems);
  $$TasksTableTableManager get tasks => $$TasksTableTableManager(_db, _db.tasks);
  $$PaymentRefusalsTableTableManager get paymentRefusals =>
      $$PaymentRefusalsTableTableManager(_db, _db.paymentRefusals);
  $$BankDebitsTableTableManager get bankDebits => $$BankDebitsTableTableManager(_db, _db.bankDebits);
  $$RepeatAnswersTableTableManager get repeatAnswers => $$RepeatAnswersTableTableManager(_db, _db.repeatAnswers);
  $$VaultCategoriesTableTableManager get vaultCategories =>
      $$VaultCategoriesTableTableManager(_db, _db.vaultCategories);
  $$VaultDocumentsTableTableManager get vaultDocuments => $$VaultDocumentsTableTableManager(_db, _db.vaultDocuments);
  $$UsageDaysTableTableManager get usageDays => $$UsageDaysTableTableManager(_db, _db.usageDays);
  $$UsageAppDaysTableTableManager get usageAppDays => $$UsageAppDaysTableTableManager(_db, _db.usageAppDays);
}

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The open database. Opened in `bootstrap()` before the first frame and
/// injected by overriding this provider.

@ProviderFor(appDatabase)
final appDatabaseProvider = AppDatabaseProvider._();

/// The open database. Opened in `bootstrap()` before the first frame and
/// injected by overriding this provider.

final class AppDatabaseProvider extends $FunctionalProvider<AppDatabase, AppDatabase, AppDatabase>
    with $Provider<AppDatabase> {
  /// The open database. Opened in `bootstrap()` before the first frame and
  /// injected by overriding this provider.
  AppDatabaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appDatabaseProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appDatabaseHash();

  @$internal
  @override
  $ProviderElement<AppDatabase> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  AppDatabase create(Ref ref) {
    return appDatabase(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppDatabase value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<AppDatabase>(value));
  }
}

String _$appDatabaseHash() => r'fbd240c8e363c6240a96c362d3e339f5fb6b81a8';
