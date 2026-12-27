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
  test(
    'SQLite row mappers preserve jar metadata, notification toggles, customization, and +/- records',
    () {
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
        notificationsEnabled: false,
        deadlineReminderEnabled: false,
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
      expect(restored.notificationsEnabled, isFalse);
      expect(restored.deadlineReminderEnabled, isFalse);
      expect(restored.totalDeposits, 1000);
      expect(restored.totalWithdrawals, 300);
      expect(restored.totalAmount, 700);
    },
  );

  test(
    'Weekly/Monthly Summary calculations and 3d/7d Re-engagement pools work accurately',
    () {
      final noti = NotificationService(
        localStore: InMemoryPiggyStore(),
        remoteApi: RemotePiggyApiService(),
        enablePlatformPlugins: false,
      );
      expect(NotificationService.reengagement3DayMessages.length, greaterThanOrEqualTo(8));
      expect(NotificationService.reengagement7DayMessages.length, greaterThanOrEqualTo(8));

      final now = DateTime(2026, 12, 27, 20, 0);
      final jar = PiggyBankJar(
        id: 'jar_sum',
        name: 'กระปุกหลัก',
        goalAmount: 5000,
        createdAt: DateTime(2026, 12, 1),
        customization: const PigCustomization(),
        isActive: true,
        records: <DepositRecord>[
          // This week: ฿360
          DepositRecord(
            id: 'r1',
            item: MoneyItem.cashCheck(360),
            timestamp: now.subtract(const Duration(days: 2)),
          ),
          // Previous week: ฿300 -> +20% increase!
          DepositRecord(
            id: 'r2',
            item: MoneyItem.cashCheck(300),
            timestamp: now.subtract(const Duration(days: 9)),
          ),
        ],
      );

      final weekly = noti.buildWeeklySummaryText(<PiggyBankJar>[jar], now);
      expect(weekly, contains('฿360'));
      expect(weekly, contains('20%'));

      final monthly = noti.buildMonthlySummaryText(<PiggyBankJar>[jar], now);
      expect(monthly, contains('2 ครั้ง'));
      expect(monthly, contains('฿660'));
    },
  );

  test(
    'Offline-first repository persists locally and syncs CRUD calls to REST API',
    () async {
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

      await repo.syncFromServer(
        baseUrl: 'http://localhost:3000',
        token: 'jwt_123',
      );
      final newJar = repo.createActiveJar(name: 'ซื้อกล้อง', goalAmount: 15000);
      repo.addDeposit(MoneyItem.defaultBanknotes.last);
      repo.updateJar(
        jarId: newJar.id,
        goalAmount: 18000,
        notificationsEnabled: false,
      );
      repo.deleteJar(newJar.id);

      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(recordedCalls, contains('GET /api/jars'));
      expect(recordedCalls, contains('POST /api/jars'));
      expect(recordedCalls, contains('POST /api/jars/${newJar.id}/transactions'));
      expect(recordedCalls, contains('PUT /api/jars/${newJar.id}'));
      expect(recordedCalls, contains('DELETE /api/jars/${newJar.id}'));

      final hydratedRepo = PiggyBankRepository(localStore: localStore);
      final loaded = await hydratedRepo.hydrateFromLocal();
      expect(loaded, isTrue);
      expect(hydratedRepo.unlockProgressAmount, 1000);
    },
  );

  testWidgets(
    'AuthScreen Register -> Profile Bottom Tab -> Separated Notifications Dialog (Inbox + Settings + Per-Jar + Summaries)',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const utf8Json = <String, String>{
        'content-type': 'application/json; charset=utf-8',
      };

      final mockClient = MockClient((http.Request req) async {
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
            headers: utf8Json,
          );
        }
        if (req.method == 'GET' && req.url.path == '/api/notifications') {
          return http.Response(
            jsonEncode(<String, dynamic>{'notifications': <dynamic>[]}),
            200,
            headers: utf8Json,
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
        return http.Response(
          jsonEncode(<String, dynamic>{'ok': true}),
          200,
          headers: utf8Json,
        );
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

      // 1. Register new member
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

      // 2. Navigate to dedicated Profile tab in bottom nav bar
      expect(find.byKey(const Key('nav_tab_profile')), findsOneWidget);
      await tester.tap(find.byKey(const Key('nav_tab_profile')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 320));
      expect(find.byKey(const Key('profile_page_scroll')), findsOneWidget);
      expect(find.text('น้องหมูคนเก่ง'), findsOneWidget);
      expect(find.byKey(const Key('sync_now_button')), findsOneWidget);

      // 3. Open separated Notifications dialog from top-right comic bell icon
      await tester.tap(find.byKey(const Key('account_notifications_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 280));

      // Switch to Settings tab inside Notifications dialog
      await tester.tap(find.byKey(const Key('noti_tab_settings')));
      await tester.pump();

      // Toggle per-jar notification switch for jar_1
      await tester.ensureVisible(find.byKey(const Key('jar_noti_switch_jar_1')));
      await tester.tap(find.byKey(const Key('jar_noti_switch_jar_1')));
      await tester.pump();

      // Expand Demo tester and fire Offline, Re-engagement, Weekly Summary, & Online Push
      await tester.ensureVisible(
        find.byKey(const Key('toggle_demo_noti_tools')),
      );
      await tester.tap(find.byKey(const Key('toggle_demo_noti_tools')));
      await tester.pump();

      for (final btnKey in const <String>[
        'test_offline_notification_button',
        'test_reengage_3d_button',
        'test_weekly_summary_button',
        'test_online_notification_button',
      ]) {
        await tester.ensureVisible(find.byKey(Key(btnKey)));
        await tester.tap(find.byKey(Key(btnKey)));
        await tester.pump();
      }
      await tester.pump(const Duration(milliseconds: 200));

      // Switch back to Inbox tab and verify all 4 semantic categories appear!
      await tester.ensureVisible(find.byKey(const Key('noti_tab_inbox')));
      await tester.tap(find.byKey(const Key('noti_tab_inbox')));
      await tester.pump();

      expect(find.text('OFFLINE'), findsOneWidget);
      expect(find.text('คิดถึง'), findsOneWidget);
      expect(find.text('สรุปผล'), findsOneWidget);
      expect(find.text('ONLINE'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
