import 'package:flutter/material.dart';
import 'package:beroget_agent/core/widgets/ui.dart';

class LoginHero extends StatelessWidget {
  const LoginHero({super.key});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF0E1B4D), Color(0xFF2F6BFF)]),
        ),
        child: const SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 10, 20, 22),
            child: Column(
              children: [
                CibilBadge(size: 92),
                SizedBox(height: 12),
                Text(
                  'CIBIL Broget AI',
                  style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.6),
                ),
                SizedBox(height: 4),
                Text(
                  'CIBIL score desk for agents',
                  style: TextStyle(color: Color(0xFFD6E4FF), fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class LoginLoginCard extends StatelessWidget {
  const LoginLoginCard({
    super.key,
    required this.email,
    required this.password,
    required this.hidden,
    required this.remember,
    required this.error,
    required this.pending,
    required this.onToggleHidden,
    required this.onRemember,
    required this.onForgot,
    required this.onSubmit,
  });

  final TextEditingController email;
  final TextEditingController password;
  final bool hidden;
  final bool remember;
  final String error;
  final bool pending;
  final VoidCallback onToggleHidden;
  final ValueChanged<bool?> onRemember;
  final VoidCallback onForgot;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFEEF1F6)),
        boxShadow: const [BoxShadow(color: Color(0x142F6BFF), blurRadius: 28, offset: Offset(0, 12))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Welcome Back',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.5, color: dashNavy),
          ),
          const SizedBox(height: 4),
          const Text('Sign in with the email your branch gave you.', style: TextStyle(color: Color(0xFF8B95A7), fontSize: 13, height: 1.3)),
          const SizedBox(height: 16),
          const Text(
            'Email Address',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF3D4658)),
          ),
          const SizedBox(height: 6),
          LoginField(controller: email, hint: 'name@brogetai.com', icon: Icons.mail_outline, keyboard: TextInputType.emailAddress),
          const SizedBox(height: 12),
          const Text(
            'Password',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF3D4658)),
          ),
          const SizedBox(height: 6),
          LoginField(
            controller: password,
            hint: 'At least 8 characters',
            icon: Icons.lock_outline,
            hidden: hidden,
            onToggle: onToggleHidden,
            onSubmit: onSubmit,
          ),
          if (error.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(color: const Color(0xFFFFF6E5), borderRadius: BorderRadius.circular(10)),
              child: Text(
                error,
                style: const TextStyle(color: Color(0xFFB45309), fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              SizedBox(
                width: 22,
                height: 22,
                child: Checkbox(
                  value: remember,
                  activeColor: dashBlue,
                  side: const BorderSide(color: Color(0xFFD5DDEA)),
                  onChanged: onRemember,
                ),
              ),
              const SizedBox(width: 6),
              const Text(
                'Remember me',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF3D4658)),
              ),
              const Spacer(),
              TextButton(
                onPressed: onForgot,
                style: TextButton.styleFrom(
                  foregroundColor: dashBlue,
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Forgot Password?', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: const LinearGradient(colors: [Color(0xFF4C8DFF), Color(0xFF2F6BFF)]),
              boxShadow: const [BoxShadow(color: Color(0x552F6BFF), blurRadius: 16, offset: Offset(0, 8))],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: pending ? null : onSubmit,
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  height: 50,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        pending ? 'Signing in' : 'Login',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15),
                      ),
                      const SizedBox(width: 8),
                      Icon(pending ? Icons.hourglass_top : Icons.arrow_forward, color: Colors.white, size: 18),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class LoginField extends StatelessWidget {
  const LoginField({
    super.key,
    required this.controller,
    required this.hint,
    required this.icon,
    this.keyboard,
    this.hidden = false,
    this.onToggle,
    this.onSubmit,
  });

  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final TextInputType? keyboard;
  final bool hidden;
  final VoidCallback? onToggle;
  final VoidCallback? onSubmit;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboard,
      obscureText: hidden,
      onSubmitted: onSubmit == null ? null : (_) => onSubmit!(),
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: dashNavy),
      decoration: InputDecoration(
        isDense: true,
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFFB0B8C6), fontWeight: FontWeight.w500, fontSize: 13),
        prefixIcon: Icon(icon, size: 18, color: const Color(0xFF9AA3B2)),
        suffixIcon: onToggle == null
            ? null
            : IconButton(
                onPressed: onToggle,
                icon: Icon(hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 18, color: const Color(0xFF9AA3B2)),
              ),
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE6EBF3)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE6EBF3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: dashBlue, width: 1.3),
        ),
      ),
    );
  }
}

class LoginFeatureRow extends StatelessWidget {
  const LoginFeatureRow({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: deskShadow,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEEF1F6)),
      ),
      child: const Row(
        children: [
          LoginFeature(icon: Icons.groups_outlined, color: dashBlue, tint: Color(0xFFE8F0FF), label: 'Customer\nfiles'),
          LoginFeature(icon: Icons.speed, color: Color(0xFF16A34A), tint: Color(0xFFE8F8EE), label: 'CIBIL\nchecks'),
          LoginFeature(icon: Icons.picture_as_pdf_outlined, color: Color(0xFFD97706), tint: Color(0xFFFFF6E8), label: 'Print &\ndownload'),
          // LoginFeature(icon: Icons.badge_outlined, color: Color(0xFFD97706), tint: Color(0xFFFFF6E8), label: 'KYC\ndocuments'),
        ],
      ),
    );
  }
}

class LoginFeature extends StatelessWidget {
  const LoginFeature({super.key, required this.icon, required this.color, required this.tint, required this.label});

  final IconData icon;
  final Color color;
  final Color tint;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, height: 1.2, fontWeight: FontWeight.w700, color: Color(0xFF5C677A)),
          ),
        ],
      ),
    );
  }
}
