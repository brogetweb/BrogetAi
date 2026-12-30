import 'package:flutter/material.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:beroget_agent/core/widgets/ui.dart';
import 'package:beroget_agent/features/auth/presentation/widgets/login_widgets.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> with SingleTickerProviderStateMixin {
  final email = TextEditingController();
  final password = TextEditingController();
  late final AnimationController motion;
  late final CurvedAnimation slide;
  late final Animation<Offset> rise;
  var hidden = true;
  var remember = true;
  var pending = false;
  var error = '';

  @override
  void initState() {
    super.initState();
    motion = AnimationController(vsync: this, duration: const Duration(milliseconds: 640));
    slide = CurvedAnimation(parent: motion, curve: Curves.easeOutCubic);
    rise = Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero).animate(slide);
    motion.forward();
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    slide.dispose();
    motion.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (pending) return;
    final store = ref.read(agentStoreProvider);
    final address = email.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(address)) {
      const message = 'Use the email on your agent account.';
      setState(() => error = message);
      store.showToast(false, 'Could not sign in', message);
      return;
    }
    if (password.text.length < 8) {
      const message = 'Password needs at least 8 characters.';
      setState(() => error = message);
      store.showToast(false, 'Could not sign in', message);
      return;
    }
    setState(() {
      pending = true;
      error = '';
    });
    final failure = await store.signIn(address, password.text);
    if (!mounted) return;
    setState(() {
      pending = false;
      error = failure ?? '';
    });
  }

  void forgot() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset is not open yet'),
        content: const Text('Password reset stays with the agent API. It is not connected on this device.'),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      backgroundColor: dashWash,
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.zero,
        children: [
          const LoginHero(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Column(
              children: [
                FadeTransition(
                  opacity: reduce ? const AlwaysStoppedAnimation(1) : slide,
                  child: SlideTransition(
                    position: reduce ? const AlwaysStoppedAnimation(Offset.zero) : rise,
                    child: LoginLoginCard(
                      email: email,
                      password: password,
                      hidden: hidden,
                      remember: remember,
                      error: error,
                      pending: pending,
                      onToggleHidden: () => setState(() => hidden = !hidden),
                      onRemember: (value) => setState(() => remember = value ?? false),
                      onForgot: forgot,
                      onSubmit: submit,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const LoginFeatureRow(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
