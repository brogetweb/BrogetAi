import 'package:flutter/material.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:beroget_agent/features/account/presentation/pages/account_page.dart';
import 'package:beroget_agent/features/cibil/presentation/pages/cibil_page.dart';
import 'package:beroget_agent/features/customers/presentation/pages/customers_page.dart';
import 'package:beroget_agent/features/home/presentation/pages/home_page.dart';
import 'package:beroget_agent/app/menu/agent_menu.dart';
import 'package:beroget_agent/core/widgets/ui.dart';
import 'package:beroget_agent/app/shell/widgets/desk_shell_widgets.dart';

class DeskShell extends ConsumerStatefulWidget {
  const DeskShell({super.key});

  @override
  ConsumerState<DeskShell> createState() => _DeskShellState();
}

class _DeskShellState extends ConsumerState<DeskShell> with WidgetsBindingObserver {
  final scaffoldKey = GlobalKey<ScaffoldState>();
  var index = 0;
  DateTime _synced = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync(force: true));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _sync();
  }

  void _sync({bool force = false}) {
    if (!mounted) return;
    final now = DateTime.now();
    if (!force && now.difference(_synced) < const Duration(seconds: 20)) return;
    _synced = now;
    ref.read(agentStoreProvider).refreshDesk();
  }

  void go(int value) {
    if (index == value) return;
    setState(() => index = value);
  }

  @override
  Widget build(BuildContext context) {
    return DeskNav(
      index: index,
      openMenu: () => scaffoldKey.currentState?.openDrawer(),
      go: go,
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: dashWash,
        drawerEnableOpenDragGesture: true,
        drawerEdgeDragWidth: 32,
        drawer: AgentMenu(
          index: index,
          onTab: (value) {
            Navigator.of(context).pop();
            go(value);
          },
          onClose: () => Navigator.of(context).pop(),
        ),
        body: IndexedStack(index: index, children: const [HomeScreen(), CustomersScreen(), CibilScreen(), AccountScreen()]),
        bottomNavigationBar: DeskDeskBar(index: index, onPick: go),
      ),
    );
  }
}
