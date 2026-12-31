// Screenshot harness (not part of the normal suite). Run with:
//   flutter test test/_shots --dart-define=SHOTS=<out dir> [--dart-define=ONLY=a,b]
import 'dart:io';
import 'dart:ui' as ui;

import 'package:beroget_agent/app/shell/desk_shell.dart';
import 'package:beroget_agent/core/network/api.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:beroget_agent/core/theme/app_theme.dart';
import 'package:beroget_agent/features/cibil/presentation/widgets/cibil_fetch_widgets.dart';
import 'package:beroget_agent/core/widgets/toast.dart';
import 'package:beroget_agent/core/widgets/ui.dart';
import 'package:beroget_agent/features/auth/presentation/pages/login_page.dart';
import 'package:beroget_agent/features/cibil/presentation/pages/cibil_fetch_page.dart';
import 'package:beroget_agent/features/customers/presentation/pages/customer_page.dart';
import 'package:beroget_agent/features/support/presentation/pages/support_pages.dart';
import 'package:beroget_agent/features/wallet/presentation/pages/wallet_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _out = String.fromEnvironment('SHOTS');
const _only = String.fromEnvironment('ONLY');
const _flutterRoot = 'D:/dev/flutter';

Future<void> _loadFonts() async {
  final dir = '$_flutterRoot/bin/cache/artifacts/material_fonts';
  final roboto = FontLoader('Roboto');
  for (final w in ['regular', 'medium', 'bold', 'black', 'light']) {
    final f = File('$dir/roboto-$w.ttf');
    if (f.existsSync()) roboto.addFont(Future.value(ByteData.view(f.readAsBytesSync().buffer)));
  }
  await roboto.load();
  final icons = File('$dir/materialicons-regular.otf').readAsBytesSync();
  await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.view(icons.buffer)))).load();
}

AgentStore _seed() {
  final store = AgentStore()
    ..signedIn = true
    ..agentName = 'Md Gafru'
    ..agentCode = 'BG9604'
    ..agentPhone = '9876543210'
    ..agentEmail = 'agent@brogetai.com'
    ..email = 'agent@brogetai.com'
    ..desk = 'Sangli'
    ..balanceRupees = 245.44;
  store.customers.addAll([
    Customer(id: 'c1', name: 'Rohit Sharma', phone: '9822012345', city: '', kyc: KycStatus.pending, cibil: CibilState.ready, sampleScore: 782, pan: 'ABCPS1234K', email: 'rohit@example.com', dob: DateTime(1990, 4, 12)),
    Customer(id: 'c2', name: 'Priya Patil', phone: '9822054321', city: '', kyc: KycStatus.review, cibil: CibilState.ready, sampleScore: 648, pan: 'BCDPP5678L', email: 'priya@example.com', dob: DateTime(1994, 9, 3)),
    Customer(id: 'c3', name: 'Amit Kulkarni', phone: '9822099887', city: '', kyc: KycStatus.pending, pan: 'CDEPK9012M', email: 'amit@example.com', dob: DateTime(1988, 1, 21)),
  ]);
  final now = DateTime.now();
  store.checks.addAll([
    AgentCreditCheck(id: 'r1', name: 'Rohit Sharma', mobile: '9822012345', status: 'ready', checkedAt: now.subtract(const Duration(hours: 3)), score: 782),
    AgentCreditCheck(id: 'r2', name: 'Priya Patil', mobile: '9822054321', status: 'ready', checkedAt: now.subtract(const Duration(days: 2)), score: 648),
  ]);
  store.wallet.addAll([
    WalletEntry(id: 'w1', kind: WalletKind.usage, amount: 61.36, status: WalletStatus.success, note: 'CIBIL check · Rohit Sharma', at: now.subtract(const Duration(hours: 3))),
    WalletEntry(id: 'w2', kind: WalletKind.topUp, amount: 500, status: WalletStatus.success, note: 'Razorpay top-up', at: now.subtract(const Duration(days: 1))),
  ]);
  store.notices.add(DeskNotice(title: 'Credit analytics report', body: 'Rohit Sharma · 782'));
  return store;
}

final _key = GlobalKey();

Future<void> _shot(WidgetTester tester, String name, Widget page, {double height = 844, int settleMs = 1200, Future<void> Function()? act}) async {
  if (_only.isNotEmpty && !_only.split(',').contains(name)) return;
  tester.view.physicalSize = Size(390, height) * 2;
  tester.view.devicePixelRatio = 2;
  final store = _seed();
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [agentStoreProvider.overrideWith((ref) => store)],
      child: RepaintBoundary(
        key: _key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: agentTheme(),
          builder: (context, child) => Stack(children: [child!, const AgentToastHost()]),
          home: page,
        ),
      ),
    ),
  );
  for (var i = 0; i < settleMs ~/ 100; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  if (act != null) {
    await act();
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }
  // Let asset images finish decoding (real async work) before capture.
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.runAsync(() async {
    final boundary = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void main() {
  testWidgets('shots', (tester) async {
    await tester.runAsync(_loadFonts);
    AgentApi.instance = AgentApi.build(log: false);
    await _shot(tester, 'login', const LoginScreen(), height: 1000);
    await _shot(tester, 'home', const DeskShell(), height: 1500);
    await _shot(tester, 'customers', const DeskShell(), height: 1200, act: () => tester.tap(find.text('Customers').last));
    await _shot(tester, 'cibil', const DeskShell(), height: 1200, act: () => tester.tap(find.text('CIBIL').last));
    await _shot(tester, 'profile', const DeskShell(), height: 1500, act: () => tester.tap(find.text('Profile').last));
    await _shot(tester, 'menu', const DeskShell(), act: () async => tester.firstState<ScaffoldState>(find.byType(Scaffold)).openDrawer());
    await _shot(tester, 'wallet', const WalletPage(), height: 1200);
    await _shot(
      tester,
      'toast',
      const WalletPage(),
      height: 600,
      act: () async => ProviderScope.containerOf(tester.element(find.byType(WalletPage))).read(agentStoreProvider).showToast(true, 'Report ready', 'Rohit Sharma · 782'),
    );
    await _shot(
      tester,
      'toast_error',
      const WalletPage(),
      height: 600,
      act: () async => ProviderScope.containerOf(tester.element(find.byType(WalletPage)))
          .read(agentStoreProvider)
          .showToast(false, 'Low balance', 'Add ₹61.36 before this credit check.'),
    );
    await _shot(tester, 'add_money', const AddMoneyPage(), height: 1000);
    await _shot(tester, 'cibil_fetch', const CibilFetchPage(id: 'c3'), height: 1500);
    Widget scorePage(int? score, String message) => Scaffold(
      appBar: AppBar(title: const Text('Credit report')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        children: [
          CibilFetchResult(
            customer: Customer(id: 'c1', name: 'Rohit Sharma', phone: '9822012345', city: 'Sangli', state: 'Maharashtra', kyc: KycStatus.pending, pan: 'ABCPS1234K', email: 'rohit@example.com'),
            score: score,
            message: message,
            reportId: '',
          ),
        ],
      ),
    );
    await _shot(tester, 'cibil_score', scorePage(782, 'Credit report ready'), height: 1500);
    await _shot(tester, 'cibil_score_none', scorePage(null, 'No credit history found for this customer.'), height: 1500);
    await _shot(tester, 'customer', const CustomerPage(id: 'c1'), height: 1400);
    await _shot(tester, 'add_customer', const AddCustomerPage(), height: 1200);
    await _shot(tester, 'alerts', const AlertsPage(), height: 900);
    await _shot(tester, 'support', const HelpSupportPage(), height: 1300);
  }, skip: _out.isEmpty);
}
