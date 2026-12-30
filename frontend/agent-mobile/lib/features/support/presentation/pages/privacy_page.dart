import 'package:flutter/material.dart';
import 'package:beroget_agent/features/support/presentation/widgets/support_widgets.dart';

class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const SupportSupportFrame(
      title: 'Privacy Policy',
      children: [
        SupportIntro(
          icon: Icons.shield_outlined,
          wash: Color(0xFFE8F8EE),
          color: Color(0xFF16A34A),
          title: 'Your data on this desk',
          body: 'Broget AI keeps the agent desk private. Here is what stays on the phone, and what is masked.',
        ),
        SizedBox(height: 14),
        SupportClause(index: '01', title: 'What is stored', body: 'Customer profiles, consents, and score results stay in the app session on this device.'),
        // SupportClause(index: '01', title: 'What is stored', body: 'Customer profiles, consents, KYC labels, and score results stay in the app session on this device.'),
        SupportClause(
          index: '02',
          title: 'PAN and Aadhaar',
          body: 'You enter them on the add-customer form so a check can run. Outside that form they are masked on the customer file and on the score screen.',
        ),
        SupportClause(index: '03', title: 'Reports', body: 'A ready credit report can be printed or downloaded as a PDF from the check screen.'),
        // SupportClause(index: '03', title: 'Documents', body: 'KYC previews are shown in the app. A file is not sent to a server from this build.'),
        SupportClause(
          index: '04',
          title: 'How long it stays',
          body: 'Records remain until you restart the app. Signing out ends the session. It does not upload the desk somewhere else.',
        ),
      ],
    );
  }
}
