import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:broget_book/core/network/book_api.dart';
import 'package:broget_book/features/auth/presentation/pages/login_page.dart';
import 'package:broget_book/features/profile/data/profile_store.dart';
import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/widgets/common_widgets.dart';
import 'package:broget_book/features/profile/presentation/widgets/profile_widgets.dart';
import 'package:broget_book/core/utils/errors.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({this.forceCreate = false, this.showBack = false, super.key});

  final bool forceCreate;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ProfileStore.instance,
      builder: (context, _) {
        final profile = ProfileStore.instance.profile;
        if (profile == null || forceCreate) {
          return CreateProfilePage(existing: profile, bookingGate: forceCreate);
        }
        return ProfileView(profile: profile, showBack: showBack);
      },
    );
  }
}

class CreateProfilePage extends StatefulWidget {
  const CreateProfilePage({this.existing, this.bookingGate = false, super.key});

  final BookProfile? existing;
  final bool bookingGate;

  @override
  State<CreateProfilePage> createState() => _CreateProfilePageState();
}

class _CreateProfilePageState extends State<CreateProfilePage> {
  late final nameCtrl = TextEditingController(text: widget.existing?.fullName ?? '');
  late final emailCtrl = TextEditingController(text: widget.existing?.email ?? '');
  late final phoneCtrl = TextEditingController(text: widget.existing?.phone ?? '');
  late final cityCtrl = TextEditingController(text: widget.existing?.city ?? '');
  final passwordCtrl = TextEditingController();
  late var gender = widget.existing?.gender ?? 'Male';
  var saving = false;
  final formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    nameCtrl.dispose();
    emailCtrl.dispose();
    phoneCtrl.dispose();
    cityCtrl.dispose();
    passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(formKey.currentState?.validate() ?? false)) return;
    setState(() => saving = true);
    try {
      if (widget.existing == null) {
        final data = await BookApi.instance.register(
          fullName: nameCtrl.text.trim(),
          email: emailCtrl.text.trim(),
          phone: digitsPhone(phoneCtrl.text),
          password: passwordCtrl.text,
          city: cityCtrl.text.trim(),
          gender: gender,
        );
        final user = Map<String, dynamic>.from(data['user'] as Map? ?? {});
        await ProfileStore.instance.saveSession(
          profile: BookProfile.fromJson(user),
          accessToken: '${data['accessToken'] ?? ''}',
          refreshToken: '${data['refreshToken'] ?? ''}',
        );
      } else {
        await ProfileStore.instance.save(
          BookProfile(
            id: widget.existing!.id,
            fullName: nameCtrl.text.trim(),
            email: emailCtrl.text.trim(),
            phone: phoneCtrl.text.trim(),
            gender: gender,
            city: cityCtrl.text.trim(),
          ),
        );
      }
      if (!mounted) return;
      showBookToast(
        context,
        widget.existing == null ? (widget.bookingGate ? 'Account created. Continue booking.' : 'Account created successfully') : 'Profile updated successfully',
        kind: BookToastKind.success,
        icon: widget.existing == null ? Icons.person_add_alt_1_rounded : Icons.check_circle_rounded,
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      showBookToast(context, friendlyError(e), kind: BookToastKind.error);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      backgroundColor: bookWash,
      body: Form(
        key: formKey,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              padding: EdgeInsets.fromLTRB(16, top + 8, 16, 20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF0B1F3A), Color(0xFF0052CC), Color(0xFF0066FF)],
                ),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.12), foregroundColor: Colors.white),
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.asset(
                          'assets/images/app_icon.png',
                          width: 48,
                          height: 48,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            width: 48,
                            height: 48,
                            alignment: Alignment.center,
                            color: Colors.white,
                            child: const Icon(Icons.person_add_alt_1_rounded, color: bookBlueBright),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              editing ? 'Edit profile' : 'Create profile',
                              style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 20, height: 1.1),
                            ),
                            Text(
                              widget.bookingGate
                                  ? 'Needed before you book a ticket'
                                  : (editing ? 'Keep your travel details updated' : 'Join Book by Broget AI'),
                              style: GoogleFonts.poppins(color: Colors.white70, fontWeight: FontWeight.w500, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(
                children: [
                  SoftCard(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                    child: Column(
                      children: [
                        ProfileField(
                          controller: nameCtrl,
                          label: 'Full name',
                          hint: 'Rahul Sharma',
                          icon: Icons.badge_outlined,
                          validator: (v) => (v == null || v.trim().length < 2) ? 'Name required' : null,
                        ),
                        const SizedBox(height: 8),
                        ProfileField(
                          controller: emailCtrl,
                          label: 'Email',
                          hint: 'you@email.com',
                          icon: Icons.email_outlined,
                          keyboard: TextInputType.emailAddress,
                          validator: (v) {
                            final value = v?.trim() ?? '';
                            if (!value.contains('@') || !value.contains('.')) return 'Valid email required';
                            return null;
                          },
                        ),
                        const SizedBox(height: 8),
                        ProfileField(
                          controller: phoneCtrl,
                          label: 'Mobile number',
                          hint: '9876543210',
                          icon: Icons.phone_outlined,
                          keyboard: TextInputType.phone,
                          validator: (v) {
                            final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
                            if (digits.length < 10) return '10-digit mobile required';
                            return null;
                          },
                        ),
                        const SizedBox(height: 8),
                        ProfileField(controller: cityCtrl, label: 'City', hint: 'Mumbai', icon: Icons.location_city_outlined),
                        if (!editing) ...[
                          const SizedBox(height: 8),
                          ProfileField(
                            controller: passwordCtrl,
                            label: 'Password',
                            hint: 'Min 6 characters',
                            icon: Icons.lock_outline_rounded,
                            obscure: true,
                            validator: (v) => (v == null || v.length < 6) ? 'Password min 6 chars' : null,
                          ),
                        ],
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Gender',
                            style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600, color: bookMuted),
                          ),
                        ),
                        const SizedBox(height: 6),
                        SegmentTabs(
                          value: gender,
                          onChanged: (value) => setState(() => gender = value),
                          items: const [('Male', 'Male'), ('Female', 'Female'), ('Other', 'Other')],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  PrimaryCta(label: saving ? 'Please wait...' : (editing ? 'Save profile' : 'Create profile'), onPressed: saving ? () {} : _save),
                  if (!editing) ...[
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginPage())),
                      child: Text('Already have an account? Sign in', style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<bool> ensureProfileForBooking(BuildContext context) async {
  if (ProfileStore.instance.hasProfile && ProfileStore.instance.hasToken) return true;

  final go = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text(
        'Sign in required',
        style: GoogleFonts.poppins(fontWeight: FontWeight.w800, color: bookNavy),
      ),
      content: Text(
        'Login or create a profile to complete booking.',
        style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 13.5, color: bookMuted, height: 1.4),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Later')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 40), padding: const EdgeInsets.symmetric(horizontal: 16)),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Continue'),
        ),
      ],
    ),
  );

  if (go != true || !context.mounted) return false;

  final created = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const CreateProfilePage(bookingGate: true)));
  return created == true && ProfileStore.instance.hasProfile;
}
