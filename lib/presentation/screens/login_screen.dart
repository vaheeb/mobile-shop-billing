import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../providers/theme_provider.dart';
import '../providers/providers.dart';
import 'terms_privacy_screen.dart';
import 'package:money_management/main.dart' show handleUserLogin;

class LoginScreen extends ConsumerWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(themeProvider);
    final accentColor = const Color(0xFF3D5AFE);
    final googleSignIn = ref.watch(googleSignInProvider);

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF131521) : Colors.white,
      body: Stack(
        children: [
          // Background Glows
          if (isDark) ...[
            Positioned(
              top: -100,
              right: -100,
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accentColor.withValues(alpha: 0.15),
                ),
              ),
            ),
            Positioned(
              bottom: -50,
              left: -50,
              child: Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accentColor.withValues(alpha: 0.1),
                ),
              ),
            ),
          ],

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 60),
                  // Logo / Icon section
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.asset(
                        'assets/images/icon.png',
                        width: 50,
                        height: 50,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  
                  // Text section
                  Text(
                    'Welcome to\nExpense Manager',
                    style: GoogleFonts.outfit(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      height: 1.2,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'The smartest way to track your spending and credit cards in one place.',
                    style: TextStyle(
                      fontSize: 16,
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                      height: 1.5,
                    ),
                  ),
                  
                  const Spacer(),

                  // Login Buttons
                  _buildLoginButton(
                    context,
                    label: 'Continue with Google',
                    icon: Icons.g_mobiledata_rounded, 
                    color: isDark ? Colors.white : Colors.black87,
                    textColor: isDark ? Colors.black87 : Colors.white,
                    onTap: () async {
                      try {
                        final account = await googleSignIn.authenticate();

                        // Set up user's isolated data boxes
                        await handleUserLogin(account.email);

                        // Persist user info to Hive
                        final settings = Hive.box('settings');
                        await settings.put('userName', account.displayName ?? 'User');
                        await settings.put('userEmail', account.email);
                        await settings.put('userPhotoUrl', account.photoUrl);
                        await settings.put('isLoggedIn', true);

                        // Update auth state — this triggers all providers to rebuild
                        // with the correct user prefix
                        ref.read(authProvider.notifier).state = true;
                        ref.read(userProvider.notifier).state = UserModel(
                          name: account.displayName ?? 'User',
                          email: account.email,
                          photoUrl: account.photoUrl,
                        );
                      } catch (error, stackTrace) {
                        debugPrint('Google Sign-In Error: $error');
                        debugPrint('Stack Trace: $stackTrace');
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Login failed: $error')),
                          );
                        }
                      }
                    },
                  ),
                  
                  const SizedBox(height: 16),
                  
                  Center(
                    child: TextButton(
                      onPressed: () {
                        Navigator.push(context, MaterialPageRoute(builder: (context) => const TermsPrivacyScreen()));
                      },
                      child: Text(
                        'Terms & Privacy Policy',
                        style: TextStyle(
                          color: isDark ? Colors.grey[500] : Colors.grey[600],
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginButton(
    BuildContext context, {
    required String label,
    required IconData icon,
    required Color color,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return Container(
      width: double.infinity,
      height: 60,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.2),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: textColor, size: 28),
              const SizedBox(width: 12),
              Text(
                label,
                style: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
