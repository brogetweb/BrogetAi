import 'package:broget_book/app/shell/book_shell.dart';
import 'package:broget_book/core/widgets/booking_ui.dart';
import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/widgets/common_widgets.dart';
import 'package:broget_book/features/profile/data/profile_store.dart';
import 'package:broget_book/core/config/app_info.dart';
import 'package:broget_book/features/bookings/data/booking_store.dart';
import 'package:broget_book/core/theme/motion.dart';
import 'package:broget_book/features/auth/presentation/pages/change_password_page.dart';
import 'package:broget_book/features/notifications/presentation/pages/notifications_page.dart';
import 'package:broget_book/features/support/presentation/pages/support_page.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:broget_book/features/profile/presentation/pages/profile_page.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({super.key, required this.profile, this.showBack = false});

  final BookProfile profile;
  final bool showBack;

  Future<void> _logout(BuildContext context) async {
    final go = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Log out?',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w800, color: bookNavy),
        ),
        content: Text(
          'You can sign in again anytime to book tickets.',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 13.5, color: bookMuted, height: 1.4),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 40), padding: const EdgeInsets.symmetric(horizontal: 16)),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (go != true) return;
    await ProfileStore.instance.clear();
    if (!context.mounted) return;
    BookShell.openHome();
    showLogoutSuccessToast(context);
  }

  void _goBack(BuildContext context) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }
    BookShell.openFlights();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bookWash,
      appBar: AppBar(
        flexibleSpace: const BookAppBarBackground(),
        leading: showBack || Navigator.of(context).canPop() ? IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => _goBack(context)) : null,
        title: const Text('My Profile'),
        automaticallyImplyLeading: false,
      ),
      body: HeaderBackdrop(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            ProfileHeroCard(profile: profile),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: bookLine),
              ),
              child: Column(
                children: [
                  ProfileInfoTile(Icons.phone_outlined, 'Mobile', profile.phone),
                  _divider(),
                  ProfileInfoTile(Icons.wc_outlined, 'Gender', profile.gender),
                  if (profile.city.isNotEmpty) ...[_divider(), ProfileInfoTile(Icons.location_city_outlined, 'City', profile.city)],
                ],
              ),
            ),
            const SizedBox(height: 16),
            Material(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: const BorderSide(color: bookLine),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  ProfileActionTile(
                    icon: Icons.edit_outlined,
                    label: 'Edit profile',
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CreateProfilePage(existing: profile))),
                  ),
                  _divider(),
                  ProfileActionTile(icon: Icons.confirmation_number_outlined, label: 'My bookings', onTap: BookShell.openBookings),
                  _divider(),
                  ProfileActionTile(
                    icon: Icons.notifications_none_rounded,
                    label: 'Trip updates',
                    onTap: () => Navigator.push(context, bookRoute(const NotificationsPage())),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Material(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: const BorderSide(color: bookLine),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  ProfileActionTile(
                    icon: Icons.lock_outline_rounded,
                    label: 'Change password',
                    onTap: () => Navigator.push(context, bookRoute(const ChangePasswordPage())),
                  ),
                  _divider(),
                  ProfileActionTile(
                    icon: Icons.support_agent_rounded,
                    label: 'Help and support',
                    onTap: () => Navigator.push(context, bookRoute(const SupportPage())),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
                foregroundColor: bookHotel,
                side: BorderSide(color: bookHotel.withValues(alpha: 0.35)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () => _logout(context),
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: Text('Log out', style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 14)),
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                'Book by Broget AI · Version $appVersion',
                style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w500, color: bookMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _divider() => const Divider(height: 1, indent: 14, endIndent: 14, color: bookLine);
}

class ProfileInfoTile extends StatelessWidget {
  const ProfileInfoTile(this.icon, this.label, this.value, {super.key});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(color: bookSoftBlue, borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, size: 18, color: bookBlueBright),
      ),
      title: Text(
        label,
        style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600, color: bookMuted),
      ),
      subtitle: Text(
        value,
        style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w700, color: bookNavy),
      ),
    );
  }
}

class ProfileActionTile extends StatelessWidget {
  const ProfileActionTile({super.key, required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(color: bookSoftBlue, borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, size: 18, color: bookBlueBright),
      ),
      title: Text(
        label,
        style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w700, color: bookNavy),
      ),
      trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8)),
    );
  }
}

class ProfileField extends StatelessWidget {
  const ProfileField({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.keyboard,
    this.validator,
    this.obscure = false,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final TextInputType? keyboard;
  final String? Function(String?)? validator;
  final bool obscure;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboard,
      obscureText: obscure,
      validator: validator,
      style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14, color: bookNavy),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: bookBlueBright, size: 20),
        filled: true,
        fillColor: bookField,
        labelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 12, color: bookMuted),
        hintStyle: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 13, color: const Color(0xFF94A3B8)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: bookLine),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: bookLine),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: bookBlueBright, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: bookHotel),
        ),
      ),
    );
  }
}

/// Top card on the profile: avatar with a gradient ring, name, email and trip counts.
class ProfileHeroCard extends StatelessWidget {
  const ProfileHeroCard({super.key, required this.profile});

  final BookProfile profile;

  @override
  Widget build(BuildContext context) {
    final initial = profile.firstName.isEmpty ? 'T' : profile.firstName[0].toUpperCase();
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), boxShadow: bookShadowCard),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: [Color(0xFF0066FF), Color(0xFFFF7A00)]),
                ),
                child: CircleAvatar(
                  radius: 28,
                  backgroundColor: Colors.white,
                  child: CircleAvatar(
                    radius: 25,
                    backgroundColor: bookSoftBlue,
                    child: Text(
                      initial,
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 22, color: bookBlue),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 17, color: bookNavy),
                    ),
                    Text(
                      profile.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 12, color: bookMuted),
                    ),
                    if (profile.city.isNotEmpty)
                      Row(
                        children: [
                          const Icon(Icons.place_outlined, size: 13, color: bookMuted),
                          const SizedBox(width: 2),
                          Text(
                            profile.city,
                            style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 11.5, color: bookMuted),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          AnimatedBuilder(
            animation: BookingStore.instance,
            builder: (context, _) {
              final total = BookingStore.instance.items.length;
              final upcoming = upcomingBookings().length;
              return Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(color: bookWash, borderRadius: BorderRadius.circular(14)),
                child: Row(
                  children: [
                    _stat('$total', total == 1 ? 'Flight booked' : 'Flights booked', BookShell.openBookings),
                    Container(width: 1, height: 28, color: bookLine),
                    _stat('$upcoming', 'Upcoming', () => Navigator.push(context, bookRoute(const NotificationsPage()))),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _stat(String value, String label, VoidCallback onTap) => Expanded(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        children: [
          Text(
            value,
            style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 18, color: bookBlue),
          ),
          Text(
            label,
            style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 11, color: bookMuted),
          ),
        ],
      ),
    ),
  );
}
