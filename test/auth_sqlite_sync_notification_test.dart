import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pig/data/local/pocket_pig_database.dart';
import 'package:pocket_pig/data/repositories/piggy_bank_repository.dart';
import 'package:pocket_pig/data/services/auth_service.dart';
import 'package:pocket_pig/data/services/background_music_service.dart';
import 'package:pocket_pig/data/services/notification_service.dart';
import 'package:pocket_pig/data/services/remote_piggy_api_service.dart';
import 'package:pocket_pig/domain/models/money_item.dart';
import 'package:pocket_pig/domain/models/pig_customization.dart';
import 'package:pocket_pig/domain/models/piggy_bank_jar.dart';
import 'package:pocket_pig/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SilentMusicService implements BackgroundMusicService {
  @override
  Future<void> ensurePlaying() async {}
  @override
  Future<void> pause() async {}
  @override
  Future<void> dispose() async {}
}

void main() {
  test('SQLite row mappers preserve jar metadata, customization, and +/- records', () {
    final original = PiggyBankJar(
      id: 'jar_travel',
      name: 'ทริปญี่ปุ่น',
      goalAmount: 25000,
      records: <DepositRecord>[
        DepositRecord(
          id: 'tx_wd_1',
          item: MoneyItem.withdrawal(300),
          timestamp: DateTime(2026, 12, 20, 14, 30),
          type: TransactionType.withdrawal,
          reasonTag: 'ค่าอาหาร',
          note: 'ราเมน',
        ),
        DepositRecord(
          id: 'tx_dep_1',
          item: MoneyItem.defaultBanknotes.last,
          timestamp: DateTime(2026, 12, 20, 12, 0),
          type: TransactionType.deposit,
        ),
      ],
      createdAt: DateTime(2026, 12, 1, 8, 0),
      targetDate: DateTime(2027, 3, 1),
      customization: const PigCustomization(
        skin: PigSkin.mint,
        headwear: PigHeadwear.wizardHat,
        eyewear: PigEyewear.cyberVisor,
      ),
      category: 'ท่องเที่ยว',
      isActive: true,
    );

    final jarRow = piggyBankJarToRow(original, sortOrder: 0);
    final recRows = original.records
        .map((DepositRecord r) => depositRecordToRow(r, jarId: original.id))
        .toList();

    final restored = piggyBankJarFromRow(
      jarRow,
      records: recRows.map(depositRecordFromRow).toList(),
    );

    expect(restored.id, original.id);
    expect(restored.name, original.name);
    expect(restored.goalAmount, 25000);
    expect(restored.category, 'ท่องเที่ยว');
    expect(restored.customization.skin, PigSkin.mint);
    expect(restored.customization.headwear, PigHeadwear.wizardHat);
    expect(restored.customization.eyewear, PigEyewear.cyberVisor);
    expect(restored.totalDeposits, 1000);
    expect(restored.totalWithdrawals, 300);
    expect(restored.totalAmount, 700);
    expect(restored.records.first.reasonTag, 'ค่าอาหาร');
    expect(restored.records.first.note, 'ราเมน');
  });

  test('Offline-first repository persists locally and syncs CRUD calls to REST API', () async {
    final recordedCalls = <String>[];
    final mockClient = MockClient((http.Request req) async {
      recordedCalls.add('${req.method} ${req.url.path}');
      if (req.method == 'GET' && req.url.path == '/api/jars') {
        return http.Response(
          jsonEncode(<String, dynamic>{
            'deletedCarryOver': 0,
            'jars': <Map<String, dynamic>>[],
          }),
          200,
        );
      }
      if (req.method == 'POST') {
        return http.Response(jsonEncode(<String, dynamic>{'ok': true}), 201);
      }
      return http.Response(jsonEncode(<String, dynamic>{'ok': true}), 200);
    });

    final localStore = InMemoryPiggyStore();
    final remoteApi = RemotePiggyApiService(httpClient: mockClient);
    final repo = PiggyBankRepository(
      localStore: localStore,
      remoteApi: remoteApi,
    );

    await repo.syncFromServer(baseUrl: 'http://localhost:3000', token: 'jwt_123');
    final newJar = repo.createActiveJar(name: 'ซื้อกล้อง', goalAmount: 15000);
    repo.addDeposit(MoneyItem.defaultBanknotes.last);
    repo.updateJar(jarId: newJar.id, goalAmount: 18000);
    repo.deleteJar(newJar.id);

    // Allow microtasks/unawaited futures to complete
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(recordedCalls, contains('GET /api/jars'));
    expect(recordedCalls, contains('POST /api/jars'));
    expect(recordedCalls, contains('POST /api/jars/${newJar.id}/transactions'));
    expect(recordedCalls, contains('PUT /api/jars/${newJar.id}'));
    expect(recordedCalls, contains('DELETE /api/jars/${newJar.id}'));

    // Verify local SQLite store also retained the carry-over deposit (1,000)
    final hydratedRepo = PiggyBankRepository(localStore: localStore);
    final loaded = await hydratedRepo.hydrateFromLocal();
    expect(loaded, isTrue);
    expect(hydratedRepo.unlockProgressAmount, 1000);
  });

  testWidgets(
    'AuthScreen Register -> Home -> Account & Offline/Online Notifications dialog works end-to-end',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final mockClient = MockClient((http.Request req) async {
        const utf8Json = <String, String>{
          'content-type': 'application/json; charset=utf-8',
        };
        if (req.method == 'POST' && req.url.path == '/api/auth/register') {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'token': 'jwt_member_token',
              'user': <String, dynamic>{
                'id': 'usr_1',
                'username': 'piggyuser',
                'email': 'piggy@test.com',
                'displayName': 'น้องหมูคนเก่ง',
              },
            }),
            201,
            headers: utf8Json,
          );
        }
        if (req.method == 'GET' && req.url.path == '/api/jars') {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'deletedCarryOver': 0,
              'jars': <Map<String, dynamic>>[],
            }),
            200,
          );
        }
        if (req.method == 'GET' && req.url.path == '/api/notifications') {
          return http.Response(
            jsonEncode(<String, dynamic>{'notifications': <dynamic>[]}),
            200,
          );
        }
        if (req.method == 'POST' && req.url.path == '/api/notifications/send') {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'notification': <String, dynamic>{
                'id': 'noti_online_1',
                'title': 'แจ้งเตือนออนไลน์จาก Server 🐷☁️',
                'body': 'ซิงก์กระปุกเรียบร้อย!',
                'channel': 'online',
                'isRead': false,
                'createdAt': DateTime.now().toIso8601String(),
              },
            }),
            201,
            headers: utf8Json,
          );
        }
        return http.Response(jsonEncode(<String, dynamic>{'ok': true}), 200);
      });

      final localStore = InMemoryPiggyStore();
      final remoteApi = RemotePiggyApiService(httpClient: mockClient);
      final authService = AuthService(
        httpClient: mockClient,
        initialBaseUrl: 'http://localhost:3000',
      );
      final notiService = NotificationService(
        localStore: localStore,
        remoteApi: remoteApi,
        enablePlatformPlugins: false,
      );

      await tester.pumpWidget(
        PocketPigApp(
          requireAuth: true,
          musicService: _SilentMusicService(),
          localStore: localStore,
          remoteApi: remoteApi,
          authService: authService,
          notificationService: notiService,
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Register tab and create a new member
      await tester.tap(find.byKey(const Key('auth_tab_register')));
      await tester.pump();
      await tester.enterText(
        find.byKey(const Key('auth_username_input')),
        'piggyuser',
      );
      await tester.enterText(
        find.byKey(const Key('auth_email_input')),
        'piggy@test.com',
      );
      await tester.enterText(
        find.byKey(const Key('auth_password_input')),
        'secret123',
      );
      await tester.ensureVisible(find.byKey(const Key('auth_submit_button')));
      await tester.tap(find.byKey(const Key('auth_submit_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Entered main Pocket Pig screen as authenticated member
      expect(find.byKey(const Key('account_notifications_button')), findsOneWidget);

      // Open Account & Notifications Center dialog
      await tester.tap(find.byKey(const Key('account_notifications_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 280));

      // Trigger Offline Notification test
      await tester.ensureVisible(
        find.byKey(const Key('test_offline_notification_button')),
      );
      await tester.tap(
        find.byKey(const Key('test_offline_notification_button')),
      );
      await tester.pump();

      // Trigger Online Notification test via Server API
      await tester.ensureVisible(
        find.byKey(const Key('test_online_notification_button')),
      );
      await tester.tap(
        find.byKey(const Key('test_online_notification_button')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      // Both OFFLINE and ONLINE notifications appear in the inbox!
      expect(find.text('OFFLINE'), findsOneWidget);
      expect(find.text('ONLINE'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
