import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:broget_book/core/network/book_api.dart';
import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/utils/errors.dart';
import 'package:broget_book/core/widgets/booking_ui.dart';
import 'package:broget_book/core/widgets/common_widgets.dart';
import 'package:broget_book/core/widgets/travel_ui.dart';

/// Change the account password. Needs the current one; the new one must be 8+ characters.
class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _form = GlobalKey<FormState>();
  final current = TextEditingController();
  final next = TextEditingController();
  final confirm = TextEditingController();
  var busy = false;

  @override
  void dispose() {
    for (final c in [current, next, confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!(_form.currentState?.validate() ?? false)) {
      HapticFeedback.mediumImpact();
      return;
    }
    setState(() => busy = true);
    try {
      await BookApi.instance.changePassword(currentPassword: current.text, newPassword: next.text);
      if (!mounted) return;
      BookToasts.success('Password updated. Use the new one next time you sign in.', icon: Icons.lock_rounded);
      Navigator.pop(context);
    } catch (e) {
      BookToasts.error(friendlyError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strength = _strength(next.text);
    return Scaffold(
      backgroundColor: bookWash,
      appBar: AppBar(flexibleSpace: const BookAppBarBackground(), title: const Text('Change password')),
      bottomNavigationBar: Container(
        padding: EdgeInsets.fromLTRB(Space.page, Space.md, Space.page, Space.md + MediaQuery.paddingOf(context).bottom),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          boxShadow: bookShadowCard,
        ),
        child: GradientCta(label: 'Save new password', icon: Icons.check_rounded, colors: flightGradient, busy: busy, onTap: _save),
      ),
      body: HeaderBackdrop(
        child: Form(
          key: _form,
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(Space.page, Space.lg, Space.page, Space.xl),
            children: [
              StaggeredColumn(
                children: [
                  BookSection(
                    title: 'Update your password',
                    subtitle: 'You stay signed in on this phone',
                    icon: Icons.lock_reset_rounded,
                    color: const Color(0xFF7C3AED),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        PasswordField(
                          controller: current,
                          label: 'Current password',
                          validator: (v) => (v ?? '').length < 6 ? 'Enter your current password' : null,
                        ),
                        const SizedBox(height: Space.md),
                        PasswordField(
                          controller: next,
                          label: 'New password',
                          onChanged: (_) => setState(() {}),
                          validator: (v) {
                            final t = v ?? '';
                            if (t.length < 8) return 'Use at least 8 characters';
                            if (t == current.text) return 'Pick a different password';
                            return null;
                          },
                        ),
                        const SizedBox(height: Space.sm),
                        _StrengthBar(level: strength),
                        const SizedBox(height: Space.md),
                        PasswordField(controller: confirm, label: 'Confirm new password', validator: (v) => v != next.text ? 'Passwords do not match' : null),
                      ],
                    ),
                  ),
                  const BookNotice('Use 8 or more characters. Mixing letters, numbers and a symbol makes it stronger.'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static int _strength(String p) {
    if (p.isEmpty) return 0;
    var score = 0;
    if (p.length >= 8) score++;
    if (p.length >= 12) score++;
    if (RegExp(r'\d').hasMatch(p) && RegExp(r'[A-Za-z]').hasMatch(p)) score++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(p)) score++;
    return score.clamp(1, 4);
  }
}

class _StrengthBar extends StatelessWidget {
  const _StrengthBar({required this.level});
  final int level;

  @override
  Widget build(BuildContext context) {
    const labels = ['', 'Weak', 'Fair', 'Good', 'Strong'];
    const colors = [bookLine, Color(0xFFDC2626), Color(0xFFF59E0B), Color(0xFF10B981), Color(0xFF059669)];
    return Row(
      children: [
        for (var i = 1; i <= 4; i++) ...[
          if (i > 1) const SizedBox(width: Space.xs),
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              height: 4,
              decoration: BoxDecoration(color: i <= level ? colors[level] : bookLine, borderRadius: BorderRadius.circular(99)),
            ),
          ),
        ],
        const SizedBox(width: Space.sm),
        SizedBox(
          width: 48,
          child: Text(
            labels[level],
            textAlign: TextAlign.end,
            style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w700, color: colors[level]),
          ),
        ),
      ],
    );
  }
}

/// Password input with a show or hide button.
class PasswordField extends StatefulWidget {
  const PasswordField({super.key, required this.controller, required this.label, this.validator, this.onChanged});

  final TextEditingController controller;
  final String label;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  var hidden = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: hidden,
      validator: widget.validator,
      onChanged: widget.onChanged,
      style: bookInputText,
      decoration: bookInputDecoration(label: widget.label, icon: Icons.lock_outline_rounded).copyWith(
        suffixIcon: IconButton(
          onPressed: () => setState(() => hidden = !hidden),
          icon: Icon(hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20, color: bookMuted),
        ),
      ),
    );
  }
}
