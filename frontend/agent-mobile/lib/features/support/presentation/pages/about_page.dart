import 'package:flutter/material.dart';
import 'package:beroget_agent/core/widgets/ui.dart';
import 'package:beroget_agent/features/support/presentation/widgets/support_widgets.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const SupportSupportFrame(
      title: 'About CIBIL Broget AI',
      children: [
        SupportAboutHero(),
        SizedBox(height: 14),
        SupportFeature(
          icon: Icons.person_add_alt_1,
          wash: Color(0xFFEAF1FF),
          color: dashBlue,
          title: 'Customers',
          body: 'Add a customer in five steps and keep the file on your desk.',
        ),
        SupportFeature(
          icon: Icons.speed,
          wash: Color(0xFFE8F8EE),
          color: Color(0xFF16A34A),
          title: 'CIBIL Check',
          body: 'Pick a saved customer and fetch the report from their profile.',
        ),
        SupportFeature(
          icon: Icons.picture_as_pdf_outlined,
          wash: Color(0xFFFFF6E5),
          color: Color(0xFFD97706),
          title: 'PDF',
          body: 'Print or download the credit report as soon as the check is ready.',
        ),
        // SupportFeature(icon: Icons.badge_outlined, wash: Color(0xFFFFF6E5), color: Color(0xFFD97706), title: 'KYC', body: 'Aadhaar, PAN, selfie, and address proof, then submit for verification.'),
        SupportFeature(
          icon: Icons.verified_user_outlined,
          wash: Color(0xFFF3E8FF),
          color: Color(0xFF7C3AED),
          title: 'On this device',
          body: 'The desk does not approve a loan or complete a payment from here.',
        ),
      ],
    );
  }
}
