import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:beroget_agent/core/widgets/ui.dart';
import 'package:beroget_agent/features/wallet/presentation/pages/wallet_page.dart';
import 'package:beroget_agent/features/home/presentation/widgets/home_widgets.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(agentStoreProvider);
    final nav = DeskNav.of(context);
    final ready = store.customers.where((customer) => customer.cibil == CibilState.ready).length;
    final checking = store.customers.where((customer) => customer.cibil == CibilState.checking).length;
    final pending = store.customers.where((customer) => customer.cibil == CibilState.pending).length;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ColoredBox(
        color: dashWash,
        child: Stack(
          children: [
            // Gradient band behind the header; the cards scroll over it.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: MediaQuery.paddingOf(context).top + 196,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: deskHeaderGradient,
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
                ),
              ),
            ),
            SafeArea(
              bottom: false,
              child: ListView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 16),
                children: [
                  HomeTopBar(store: store, onMenu: nav.openMenu),
                  const SizedBox(height: 10),
                  HomeGreeting(store: store),
                  const SizedBox(height: 10),
                  const WalletStrip(),
                  const SizedBox(height: 10),
                  HomeHero(onCheck: () => nav.go(2)),
                  const SizedBox(height: 12),
                  const HomeSectionLabel(title: 'Desk today'),
                  const SizedBox(height: 10),
                  HomeStatGrid(total: store.customers.length, ready: ready, checking: checking, pending: pending, onOpen: () => nav.go(1)),
                  if (pending > 0) ...[const SizedBox(height: 12), HomePendingBanner(count: pending, onCheck: () => nav.go(2))],
                  const SizedBox(height: 20),
                  const HomeCheckHistory(),
                  const SizedBox(height: 20),
                  const HomeSectionLabel(title: 'Quick actions'),
                  const SizedBox(height: 10),
                  HomeQuickActions(nav: nav),
                  const SizedBox(height: 20),
                  HomeRecent(store: store, onViewAll: () => nav.go(1)),
                  const SizedBox(height: 16),
                  const HomeSecureNote(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
