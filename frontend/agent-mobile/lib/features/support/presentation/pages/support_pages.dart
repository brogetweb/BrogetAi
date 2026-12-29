import 'package:flutter/material.dart';
import 'package:beroget_agent/core/widgets/ui.dart';
import 'package:beroget_agent/features/support/presentation/widgets/support_widgets.dart';
export 'package:beroget_agent/features/support/presentation/pages/terms_page.dart';
export 'package:beroget_agent/features/support/presentation/pages/privacy_page.dart';
export 'package:beroget_agent/features/support/presentation/pages/about_page.dart';

class HelpSupportPage extends StatelessWidget {
  const HelpSupportPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SupportSupportFrame(
      title: 'Help & Support',
      children: const [
        SupportIntro(
          icon: Icons.headset_mic_outlined,
          wash: Color(0xFFEAF1FF),
          color: dashBlue,
          title: 'How can we help?',
          body: 'Answers for the desk tools you use every day. Records stay on this device.',
        ),
        SizedBox(height: 14),
        SupportFaq(
          question: 'How do I add a customer?',
          answer: 'Enter the first name, last name, mobile, date of birth, email, and PAN. Those details are used for the credit report. The fee comes out of the Broget Pay wallet.',
        ),
        SupportFaq(
          question: 'How do I check a credit analytics report?',
          answer: 'Open CIBIL Check, select the customer, choose gender, confirm consent, then view the full report or download the PDF.',
        ),
        // SupportFaq(question: 'Where do KYC documents go?', answer: 'KYC & Documents keeps Aadhaar, PAN, selfie, and address proof on this device. Submit for Verification moves the file to step 2.'),
        SupportFaq(
          question: 'How do I update my profile?',
          answer: 'Open Profile and tap Edit Profile. You can change your name, mobile number, and email. Agent ID and company stay fixed.',
        ),
        SizedBox(height: 8),
        SupportContactCard(),
      ],
    );
  }
}
