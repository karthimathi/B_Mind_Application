import 'package:flutter/material.dart';
import 'widgets.dart';

const supportEmail = 'jackdanieltricks@gmail.com'; // CHANGE THIS TO YOUR EMAIL

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  static const faqs = <List<String>>[
    [
      'How do I turn on call protection?',
      'On the home screen tap "Activate call protection" and choose BMind when Android asks. This needs Android 10 or newer.'
    ],
    [
      'A spam call was not blocked. Why?',
      'Check that: (1) call screening shows ACTIVE, (2) "Block spam calls" is on, (3) the number is in "My spam numbers", (4) your monthly limit on the Standard plan is not used up, and (5) BMind battery usage is set to Unrestricted in your phone settings.'
    ],
    [
      'How do I add or delete a reported number?',
      'Home screen > My spam numbers. Type a number and tap Add. Tap the bin icon next to a number to delete it.'
    ],
    [
      'What is the difference between Standard and Premium?',
      'Standard blocks a limited number of spam calls each month from numbers you reported. Premium has no limit and also blocks unknown numbers, private numbers and repeated callers, without ads.'
    ],
    [
      'Are my contacts uploaded?',
      'No. Contacts are checked only on your phone so people you know are never blocked.'
    ],
    [
      'Are emergency calls affected?',
      'No. Emergency calls are never screened.'
    ],
    [
      'I forgot my password.',
      'Log out, type your email on the login screen and tap "Forgot password?". We will email you a reset link.'
    ],
  ];

  @override
  Widget build(BuildContext context) => BMScaffold(
        title: 'Help',
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Glass(
            child: Column(children: [
              for (final f in faqs)
                ExpansionTile(
                  title: Text(f[0], style: const TextStyle(fontSize: 15)),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  children: [Align(alignment: Alignment.centerLeft, child: Text(f[1]))],
                ),
            ]),
          ),
          const SizedBox(height: 16),
          const Glass(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Still need help?',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              SizedBox(height: 6),
              SelectableText('Email us: $supportEmail'),
            ]),
          ),
        ]),
      );
}

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  static const sections = <List<String>>[
    [
      '1. Using BMind',
      'BMind helps you screen and block unwanted calls on your Android phone. You must be 18 or older, or use the app with a parent or guardian.'
    ],
    [
      '2. No guarantee',
      'BMind tries to block calls you choose, but we cannot promise that every unwanted call is blocked or that no wanted call is blocked. Do not rely on BMind for emergencies.'
    ],
    [
      '3. Your account',
      'Keep your password safe. You are responsible for activity in your account.'
    ],
        [
      '4. Numbers you report',
      'Only report numbers that are really unwanted. Do not use BMind to harass anyone. When you report a number, it is saved in your account and adds one report to a shared community count. The shared count contains only the phone number and the number of reports, not your name or email. Numbers reported by enough users may be blocked automatically for other users. You can delete your own list at any time.'
    ],
    [
      '5. Your data',
      'We store your email address, your reported numbers and your plan status. Your contacts are read only on your phone to avoid blocking people you know, and they are not uploaded. We do not sell your personal data.'
    ],
    [
      '6. Plans and payments',
      'The Standard plan is free. Premium costs Rs 11 per month, is paid by UPI AutoPay through our payment provider, and renews automatically every month until you cancel. You can cancel in the app (Cancel subscription) or in your UPI app, and Premium stays active until the end of the month you paid for. Payments are processed by the payment provider, and BMind does not see or store your UPI or card details. For refund requests, email us.'
    ],
    [
      '7. Advertisements',
      'The Standard plan may show advertisements provided by third parties such as Google AdMob. Premium removes advertisements.'
    ],
    [
      '8. Changes and contact',
      'We may update these terms and the app. Continued use means you accept the updated terms. Contact: $supportEmail'
    ],
    [
      '9. How does automatic spam detection work?',
      'When several BMind users report the same number, it joins a shared community list and is blocked automatically. Standard blocks the 10 most reported numbers. Premium uses the full list. Detection improves as more people report spam, and it can occasionally block a number by mistake.'
    ],
  ];

  @override
  Widget build(BuildContext context) => BMScaffold(
        title: 'Terms and Conditions',
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Glass(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final s in sections) ...[
                Text(s[0],
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(s[1]),
                const SizedBox(height: 14),
              ],
            ]),
          ),
        ]),
      );
}
