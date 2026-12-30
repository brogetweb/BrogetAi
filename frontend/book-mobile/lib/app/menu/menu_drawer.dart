import 'package:flutter/material.dart';
import 'package:broget_book/features/auth/presentation/pages/change_password_page.dart';
import 'package:broget_book/features/notifications/presentation/pages/notifications_page.dart';
import 'package:broget_book/features/support/presentation/pages/support_page.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:broget_book/features/bookings/presentation/pages/bookings_page.dart';
import 'package:broget_book/features/bus/presentation/pages/bus_trips_page.dart';
import 'package:broget_book/features/auth/presentation/pages/login_page.dart';
import 'package:broget_book/core/theme/motion.dart';
import 'package:broget_book/features/profile/presentation/pages/profile_page.dart';
import 'package:broget_book/features/profile/data/profile_store.dart';
import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/widgets/common_widgets.dart';
import 'package:broget_book/app/menu/widgets/menu_drawer_widgets.dart';

class BookMenuDrawer extends StatelessWidget {
  const BookMenuDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.white,
      child: SafeArea(
        child: AnimatedBuilder(
          animation: ProfileStore.instance,
          builder: (context, _) {
            final profile = ProfileStore.instance.profile;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  margin: const EdgeInsets.all(14),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    gradient: const LinearGradient(colors: [Color(0xFF0052CC), Color(0xFF0066FF)]),
                    boxShadow: bookShadowBlue,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: Colors.white.withValues(alpha: 0.2),
                        child: Text(
                          profile == null ? '?' : profile.firstName[0].toUpperCase(),
                          style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 20, color: Colors.white),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        profile?.fullName ?? 'Welcome Traveller',
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 16, color: Colors.white),
                      ),
                      Text(
                        profile?.email ?? 'Create profile to book tickets',
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 11.5, color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                MenuDrawerItem(
                  icon: profile == null ? Icons.person_add_alt_1_rounded : Icons.person_rounded,
                  label: profile == null ? 'Create Profile' : 'My Profile',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfilePage()));
                  },
                ),
                if (profile == null)
                  MenuDrawerItem(
                    icon: Icons.login_rounded,
                    label: 'Sign In',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginPage()));
                    },
                  ),
                if (profile != null)
                  MenuDrawerItem(
                    icon: Icons.edit_outlined,
                    label: 'Edit Profile',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(context, MaterialPageRoute(builder: (_) => CreateProfilePage(existing: profile)));
                    },
                  ),
                MenuDrawerItem(
                  icon: Icons.confirmation_number_outlined,
                  label: 'My Bookings',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const BookingsPage(showBack: true)));
                  },
                ),
                MenuDrawerItem(
                  icon: Icons.directions_bus_outlined,
                  label: 'My Bus Trips',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, bookRoute(const BusTripsPage()));
                  },
                ),
                MenuDrawerItem(
                  icon: Icons.notifications_none_rounded,
                  label: 'Trip Updates',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, bookRoute(const NotificationsPage()));
                  },
                ),
                if (profile != null)
                  MenuDrawerItem(
                    icon: Icons.lock_outline_rounded,
                    label: 'Change Password',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(context, bookRoute(const ChangePasswordPage()));
                    },
                  ),
                MenuDrawerItem(
                  icon: Icons.support_agent_rounded,
                  label: 'Help & Support',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, bookRoute(const SupportPage()));
                  },
                ),
                const Spacer(),
                if (profile != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                    child: OutlinedButton(
                      onPressed: () async {
                        await ProfileStore.instance.clear();
                        if (!context.mounted) return;
                        Navigator.pop(context);
                        showLogoutSuccessToast(context);
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: bookHotel,
                        side: const BorderSide(color: Color(0xFFFFD0D7)),
                        minimumSize: const Size.fromHeight(44),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text('Log out', style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
