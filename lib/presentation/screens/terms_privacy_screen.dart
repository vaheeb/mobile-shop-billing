import 'package:flutter/material.dart';

class TermsPrivacyScreen extends StatelessWidget {
  const TermsPrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF131521) : const Color(0xFFF8F9FE),
      appBar: AppBar(
        title: const Text('Terms & Privacy Policy', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSection(
              context,
              title: 'Terms of Service',
              lastUpdated: 'April 4, 2026',
              children: [
                _buildParagraph(context, 'By downloading and using Expense Manager, you agree to the following terms. If you do not agree, please do not use the app.'),
                _buildHeading(context, '1. Use of the App'),
                _buildParagraph(context, 'Expense Manager is a personal finance tracking tool. You may use it to record your income, expenses, debts, budgets, and manage financial accounts. You are responsible for the accuracy of the data you enter.'),
                _buildHeading(context, '2. Account and Authentication'),
                _buildParagraph(context, 'You sign in using your Google account. We use Google Sign-In solely for authentication purposes. You are responsible for maintaining the security of your Google account.'),
                _buildHeading(context, '3. Cloud Backup'),
                _buildParagraph(context, 'The app offers optional cloud backup to our servers. Backups are limited to 2 per day per user. We store your financial data securely on our servers to enable backup and restore functionality. You may choose not to use the backup feature.'),
                _buildHeading(context, '4. Acceptable Use'),
                _buildParagraph(context, 'You agree not to misuse the app, attempt to access other users\' data, reverse engineer the app, or use it for any unlawful purpose.'),
                _buildHeading(context, '5. Limitation of Liability'),
                _buildParagraph(context, 'Expense Manager is provided "as is" without warranties of any kind. Vybix Dev Studio is not responsible for any financial decisions made based on the data in this app. We are not liable for any data loss, though we take reasonable measures to prevent it.'),
                _buildHeading(context, '6. Changes to Terms'),
                _buildParagraph(context, 'We may update these terms from time to time. Continued use of the app after changes constitutes acceptance of the new terms.'),
              ],
            ),
            const SizedBox(height: 32),
            _buildSection(
              context,
              title: 'Privacy Policy',
              lastUpdated: 'April 4, 2026',
              children: [
                _buildParagraph(context, 'Your privacy is important to us. This policy explains what data we collect, how we use it, and how we protect it.'),
                _buildHeading(context, '1. Data We Collect'),
                _buildBullet(context, 'Google account information (name, email, profile photo) for authentication'),
                _buildBullet(context, 'Financial data you enter (transactions, categories, accounts, budgets, debts) stored locally on your device'),
                _buildBullet(context, 'Backup data uploaded to our servers when you choose to use the cloud backup feature'),
                _buildHeading(context, '2. How We Use Your Data'),
                _buildBullet(context, 'To provide the expense tracking functionality within the app'),
                _buildBullet(context, 'To enable cloud backup and restore of your financial records'),
                _buildBullet(context, 'To send you local notification reminders about backups and spending insights'),
                _buildHeading(context, '3. Data Storage'),
                _buildParagraph(context, 'Your financial data is stored locally on your device using encrypted local storage. If you opt to use cloud backup, your data is also stored on our secure servers. Each user\'s data is isolated and accessible only with their authenticated account.'),
                _buildHeading(context, '4. Data Sharing'),
                _buildParagraph(context, 'We do not sell, trade, or share your personal or financial data with any third parties. Your data is used solely to provide app functionality.'),
                _buildHeading(context, '5. Data Deletion'),
                _buildParagraph(context, 'You can delete your local data at any time by clearing app data or uninstalling the app. To request deletion of cloud backup data, contact us at vybixcreations@gmail.com.'),
                _buildHeading(context, '6. Third-Party Services'),
                _buildParagraph(context, 'We use Google Sign-In for authentication. Google\'s privacy policy applies to the authentication process. We do not share your financial data with Google.'),
                _buildHeading(context, '7. Notifications'),
                _buildParagraph(context, 'The app sends local notifications for backup reminders, transaction entry reminders, and spending insights. You can disable notifications from the app settings or your device settings at any time.'),
                _buildHeading(context, '8. Children\'s Privacy'),
                _buildParagraph(context, 'This app is not intended for use by children under 13. We do not knowingly collect data from children.'),
                _buildHeading(context, '9. Contact Us'),
                _buildParagraph(context, 'If you have questions about this privacy policy or your data, contact us at:'),
                _buildBullet(context, 'Email: vybixcreations@gmail.com'),
                _buildBullet(context, 'Developer: Vybix Dev Studio'),
              ],
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(BuildContext context, {required String title, required String lastUpdated, required List<Widget> children}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2135) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
          const SizedBox(height: 4),
          Text('Last updated: $lastUpdated', style: TextStyle(fontSize: 12, color: Colors.grey[500])),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildHeading(BuildContext context, String text) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 6),
      child: Text(text, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: isDark ? Colors.white : Colors.black87)),
    );
  }

  Widget _buildParagraph(BuildContext context, String text) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text, style: TextStyle(fontSize: 14, height: 1.6, color: isDark ? Colors.grey[400] : Colors.grey[700])),
    );
  }

  Widget _buildBullet(BuildContext context, String text) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(left: 12, bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 7),
            child: Container(width: 5, height: 5, decoration: BoxDecoration(color: isDark ? Colors.grey[500] : Colors.grey[600], shape: BoxShape.circle)),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: TextStyle(fontSize: 14, height: 1.6, color: isDark ? Colors.grey[400] : Colors.grey[700]))),
        ],
      ),
    );
  }
}
