import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../domain/models/auth_user.dart';
import '../../domain/models/money_item.dart';
import '../../domain/models/pig_customization.dart';
import '../../domain/models/piggy_bank_jar.dart';

/// Snapshot loaded from local SQLite storage on app startup.
class LocalPiggySnapshot {
  const LocalPiggySnapshot({
    required this.jars,
    required this.deletedCarryOver,
    this.activeJarId,
  });

  final List<PiggyBankJar> jars;
  final int deletedCarryOver;
  final String? activeJarId;
}

/// Abstract local persistence contract (implemented by SQLite on mobile and
/// an in-memory fallback on Web / unit tests).
abstract class LocalPiggyStore {
  Future<LocalPiggySnapshot?> loadAll();
  Future<void> saveAll({
    required List<PiggyBankJar> jars,
    required int deletedCarryOver,
    String? activeJarId,
  });
  Future<void> saveNotification(AppNotificationItem item);
  Future<List<AppNotificationItem>> loadNotifications();
  Future<void> markNotificationRead(String id);
  Future<void> clearAll();
}

/// Factory picking real SQLite (`sqflite`) on Android/iOS and a safe in-memory
/// store on Web where `sqflite` is unavailable.
LocalPiggyStore createDefaultLocalPiggyStore() {
  if (kIsWeb) {
    return InMemoryPiggyStore();
  }
  switch (defaultTargetPlatform) {
    case TargetPlatform.android:
    case TargetPlatform.iOS:
    case TargetPlatform.macOS:
      return SqflitePiggyStore();
    case TargetPlatform.windows:
    case TargetPlatform.linux:
    case TargetPlatform.fuchsia:
      return InMemoryPiggyStore();
  }
}

/// Real SQLite database implementation using `package:sqflite`.
///
/// Tables:
/// - `jars`: active & archived piggy bank jars + customization
/// - `transactions`: deposit (+) & withdrawal (-) history rows per jar
/// - `app_meta`: key-value metadata (`deleted_carry_over`, `active_jar_id`)
/// - `notifications_log`: offline & online notification inbox history
class SqflitePiggyStore implements LocalPiggyStore {
  SqflitePiggyStore({this.dbName = 'pocket_pig.db'});

  final String dbName;
  Database? _db;

  Future<Database> _open() async {
    final existing = _db;
    if (existing != null && existing.isOpen) {
      return existing;
    }

    final databasesPath = await getDatabasesPath();
    final dbPath = p.join(databasesPath, dbName);

    _db = await openDatabase(
      dbPath,
      version: 2,
      onConfigure: (Database db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onUpgrade: (Database db, int oldVersion, int newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'ALTER TABLE jars ADD COLUMN notifications_enabled INTEGER NOT NULL DEFAULT 1',
          );
          await db.execute(
            'ALTER TABLE jars ADD COLUMN deadline_reminder_enabled INTEGER NOT NULL DEFAULT 1',
          );
        }
      },
      onCreate: (Database db, int version) async {
        await db.execute('''
          CREATE TABLE jars (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            goal_amount INTEGER NOT NULL,
            category TEXT NOT NULL,
            skin_id TEXT NOT NULL,
            headwear_id TEXT NOT NULL,
            eyewear_id TEXT NOT NULL,
            created_at TEXT NOT NULL,
            target_date TEXT,
            completed_at TEXT,
            is_active INTEGER NOT NULL,
            sort_order INTEGER NOT NULL,
            notifications_enabled INTEGER NOT NULL DEFAULT 1,
            deadline_reminder_enabled INTEGER NOT NULL DEFAULT 1
          )
        ''');

        await db.execute('''
          CREATE TABLE transactions (
            id TEXT PRIMARY KEY,
            jar_id TEXT NOT NULL,
            type TEXT NOT NULL,
            amount INTEGER NOT NULL,
            money_kind TEXT NOT NULL,
            money_label TEXT NOT NULL,
            reason_tag TEXT,
            note TEXT,
            timestamp TEXT NOT NULL,
            FOREIGN KEY (jar_id) REFERENCES jars(id) ON DELETE CASCADE
          )
        ''');

        await db.execute('''
          CREATE TABLE app_meta (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE notifications_log (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            body TEXT NOT NULL,
            channel TEXT NOT NULL,
            is_read INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL
          )
        ''');
      },
    );
    return _db!;
  }

  @override
  Future<LocalPiggySnapshot?> loadAll() async {
    final db = await _open();
    final jarRows = await db.query('jars', orderBy: 'sort_order ASC');
    if (jarRows.isEmpty) {
      return null;
    }

    final txRows = await db.query('transactions', orderBy: 'timestamp DESC');
    final txByJar = <String, List<DepositRecord>>{};
    for (final row in txRows) {
      final jarId = row['jar_id']?.toString() ?? '';
      txByJar.putIfAbsent(jarId, () => <DepositRecord>[]).add(
            depositRecordFromRow(row),
          );
    }

    final jars = jarRows.map((Map<String, Object?> row) {
      final id = row['id']?.toString() ?? 'jar_1';
      return piggyBankJarFromRow(
        row,
        records: txByJar[id] ?? const <DepositRecord>[],
      );
    }).toList(growable: false);

    final metaRows = await db.query('app_meta');
    final meta = <String, String>{
      for (final r in metaRows)
        if (r['key'] != null && r['value'] != null)
          r['key'].toString(): r['value'].toString(),
    };

    return LocalPiggySnapshot(
      jars: jars,
      deletedCarryOver: int.tryParse(meta['deleted_carry_over'] ?? '0') ?? 0,
      activeJarId: meta['active_jar_id'],
    );
  }

  @override
  Future<void> saveAll({
    required List<PiggyBankJar> jars,
    required int deletedCarryOver,
    String? activeJarId,
  }) async {
    final db = await _open();
    await db.transaction((Transaction txn) async {
      await txn.delete('transactions');
      await txn.delete('jars');

      for (var i = 0; i < jars.length; i++) {
        final jar = jars[i];
        await txn.insert(
          'jars',
          piggyBankJarToRow(jar, sortOrder: i),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        for (final rec in jar.records) {
          await txn.insert(
            'transactions',
            depositRecordToRow(rec, jarId: jar.id),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }

      await txn.insert(
        'app_meta',
        <String, Object?>{
          'key': 'deleted_carry_over',
          'value': deletedCarryOver.toString(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      if (activeJarId != null) {
        await txn.insert(
          'app_meta',
          <String, Object?>{'key': 'active_jar_id', 'value': activeJarId},
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  @override
  Future<void> saveNotification(AppNotificationItem item) async {
    final db = await _open();
    await db.insert(
      'notifications_log',
      item.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<List<AppNotificationItem>> loadNotifications() async {
    final db = await _open();
    final rows = await db.query(
      'notifications_log',
      orderBy: 'created_at DESC',
      limit: 50,
    );
    return rows
        .map(
          (Map<String, Object?> row) => AppNotificationItem.fromJson(
            row.map((String k, Object? v) => MapEntry<String, dynamic>(k, v)),
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<void> markNotificationRead(String id) async {
    final db = await _open();
    await db.update(
      'notifications_log',
      <String, Object?>{'is_read': 1},
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  @override
  Future<void> clearAll() async {
    final db = await _open();
    await db.transaction((Transaction txn) async {
      await txn.delete('transactions');
      await txn.delete('jars');
      await txn.delete('app_meta');
    });
  }
}

/// Safe in-memory fallback store used on Web and in Flutter widget tests.
class InMemoryPiggyStore implements LocalPiggyStore {
  LocalPiggySnapshot? _snapshot;
  final List<AppNotificationItem> _notifications = <AppNotificationItem>[];

  @override
  Future<LocalPiggySnapshot?> loadAll() async => _snapshot;

  @override
  Future<void> saveAll({
    required List<PiggyBankJar> jars,
    required int deletedCarryOver,
    String? activeJarId,
  }) async {
    _snapshot = LocalPiggySnapshot(
      jars: List<PiggyBankJar>.unmodifiable(jars),
      deletedCarryOver: deletedCarryOver,
      activeJarId: activeJarId,
    );
  }

  @override
  Future<void> saveNotification(AppNotificationItem item) async {
    _notifications.removeWhere((AppNotificationItem e) => e.id == item.id);
    _notifications.insert(0, item);
  }

  @override
  Future<List<AppNotificationItem>> loadNotifications() async =>
      List<AppNotificationItem>.unmodifiable(_notifications);

  @override
  Future<void> markNotificationRead(String id) async {
    final idx = _notifications.indexWhere((AppNotificationItem e) => e.id == id);
    if (idx >= 0) {
      _notifications[idx] = _notifications[idx].copyWith(isRead: true);
    }
  }

  @override
  Future<void> clearAll() async {
    _snapshot = null;
  }
}

// ============================================================================
// Shared SQLite / JSON Serialization Helpers
// ============================================================================

Map<String, Object?> piggyBankJarToRow(
  PiggyBankJar jar, {
  required int sortOrder,
}) {
  return <String, Object?>{
    'id': jar.id,
    'name': jar.name,
    'goal_amount': jar.goalAmount,
    'category': jar.category,
    'skin_id': jar.customization.skin.id,
    'headwear_id': jar.customization.headwear.id,
    'eyewear_id': jar.customization.eyewear.id,
    'created_at': jar.createdAt.toIso8601String(),
    'target_date': jar.targetDate?.toIso8601String(),
    'completed_at': jar.completedAt?.toIso8601String(),
    'is_active': jar.isActive ? 1 : 0,
    'sort_order': sortOrder,
    'notifications_enabled': jar.notificationsEnabled ? 1 : 0,
    'deadline_reminder_enabled': jar.deadlineReminderEnabled ? 1 : 0,
  };
}

PiggyBankJar piggyBankJarFromRow(
  Map<String, Object?> row, {
  required List<DepositRecord> records,
}) {
  final skinId =
      row['skin_id']?.toString() ?? row['skinId']?.toString() ?? PigSkin.pink.id;
  final headwearId =
      row['headwear_id']?.toString() ??
      row['headwearId']?.toString() ??
      PigHeadwear.none.id;
  final eyewearId =
      row['eyewear_id']?.toString() ??
      row['eyewearId']?.toString() ??
      PigEyewear.none.id;

  final skin = PigSkin.values.firstWhere(
    (PigSkin s) => s.id == skinId,
    orElse: () => PigSkin.pink,
  );
  final headwear = PigHeadwear.values.firstWhere(
    (PigHeadwear h) => h.id == headwearId,
    orElse: () => PigHeadwear.none,
  );
  final eyewear = PigEyewear.values.firstWhere(
    (PigEyewear e) => e.id == eyewearId,
    orElse: () => PigEyewear.none,
  );

  final rawIsActive = row['is_active'] ?? row['isActive'];
  final isActive = rawIsActive == true || rawIsActive == 1;
  final rawNoti = row['notifications_enabled'] ?? row['notificationsEnabled'];
  final notificationsEnabled =
      rawNoti == null ? true : (rawNoti == true || rawNoti == 1);
  final rawDeadlineNoti =
      row['deadline_reminder_enabled'] ?? row['deadlineReminderEnabled'];
  final deadlineReminderEnabled = rawDeadlineNoti == null
      ? true
      : (rawDeadlineNoti == true || rawDeadlineNoti == 1);

  return PiggyBankJar(
    id: row['id']?.toString() ?? 'jar_1',
    name: row['name']?.toString() ?? 'กระปุกใบที่ 1',
    goalAmount:
        int.tryParse((row['goal_amount'] ?? row['goalAmount']).toString()) ??
        1000,
    records: List<DepositRecord>.unmodifiable(records),
    createdAt:
        DateTime.tryParse(
          (row['created_at'] ?? row['createdAt'])?.toString() ?? '',
        ) ??
        DateTime.now(),
    targetDate: DateTime.tryParse(
      (row['target_date'] ?? row['targetDate'])?.toString() ?? '',
    ),
    completedAt: DateTime.tryParse(
      (row['completed_at'] ?? row['completedAt'])?.toString() ?? '',
    ),
    customization: PigCustomization(
      skin: skin,
      headwear: headwear,
      eyewear: eyewear,
    ),
    category: row['category']?.toString() ?? 'ออมทั่วไป',
    isActive: isActive,
    notificationsEnabled: notificationsEnabled,
    deadlineReminderEnabled: deadlineReminderEnabled,
  );
}

Map<String, Object?> depositRecordToRow(
  DepositRecord rec, {
  required String jarId,
}) {
  return <String, Object?>{
    'id': rec.id,
    'jar_id': jarId,
    'type': rec.isWithdrawal ? 'withdrawal' : 'deposit',
    'amount': rec.amount,
    'money_kind': rec.item.kind.name,
    'money_label': rec.item.label,
    'reason_tag': rec.reasonTag,
    'note': rec.note,
    'timestamp': rec.timestamp.toIso8601String(),
  };
}

DepositRecord depositRecordFromRow(Map<String, Object?> row) {
  final typeStr = row['type']?.toString() ?? 'deposit';
  final isWithdrawal = typeStr == 'withdrawal';
  final amount = int.tryParse(row['amount']?.toString() ?? '0') ?? 0;
  final kindStr =
      row['money_kind']?.toString() ?? row['moneyKind']?.toString() ?? 'coin';
  final timestamp =
      DateTime.tryParse(row['timestamp']?.toString() ?? '') ?? DateTime.now();

  final MoneyItem item;
  if (isWithdrawal) {
    item = MoneyItem.withdrawal(amount);
  } else if (kindStr == MoneyKind.coin.name) {
    item = MoneyItem.defaultCoins.firstWhere(
      (MoneyItem c) => c.value == amount,
      orElse: () => MoneyItem.cashCheck(amount),
    );
  } else if (kindStr == MoneyKind.banknote.name) {
    item = MoneyItem.defaultBanknotes.firstWhere(
      (MoneyItem b) => b.value == amount,
      orElse: () => MoneyItem.cashCheck(amount),
    );
  } else {
    item = MoneyItem.cashCheck(amount);
  }

  return DepositRecord(
    id: row['id']?.toString() ?? 'rec_${timestamp.microsecondsSinceEpoch}',
    item: item,
    timestamp: timestamp,
    type: isWithdrawal ? TransactionType.withdrawal : TransactionType.deposit,
    reasonTag: (row['reason_tag'] ?? row['reasonTag'])?.toString(),
    note: row['note']?.toString(),
  );
}
