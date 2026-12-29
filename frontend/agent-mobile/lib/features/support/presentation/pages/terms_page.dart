import 'package:flutter/material.dart';
import 'package:beroget_agent/features/support/presentation/widgets/support_widgets.dart';

class TermsPage extends StatelessWidget {
  const TermsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const SupportSupportFrame(
      title: 'Terms & Conditions',
      children: [
        SupportIntro(
          icon: Icons.article_outlined,
          wash: Color(0xFFFFF6E5),
          color: Color(0xFFD97706),
          title: 'Desk terms',
          body: 'These terms describe how the Broget AI agent desk works on this device.',
        ),
        SizedBox(height: 14),
        SupportClause(
          index: '01',
          title: 'The desk',
          body: 'The app is a working desk for customers and CIBIL checks. It does not approve a loan or complete a payment.',
        ),
        // SupportClause(index: '01', title: 'The desk', body: 'The app is a working desk for customers, KYC, and CIBIL checks. It does not approve a loan or complete a payment.'),
        SupportClause(
          index: '02',
          title: 'Customer records',
          body: 'Names, contact details, and identity fields you enter stay on this device until the app restarts. You are responsible for what you type.',
        ),
        SupportClause(
          index: '03',
          title: 'Credit checks',
          body: 'A check runs only after you add a customer or select one on CIBIL Check. The score shown is the one saved for that customer on this desk.',
        ),
        SupportClause(
          index: '04',
          title: 'Your account',
          body: 'Keep your password private. Signing out ends the session on this device. Profile edits stay until the app restarts.',
        ),
      ],
    );
  }
}
