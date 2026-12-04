import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:leftover_mobile/config.dart';
import 'package:leftover_mobile/screens/login_page.dart';
import 'package:leftover_mobile/screens/register_page.dart';
import 'package:leftover_mobile/services/auth_storage.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _isLoggingOut = false;
  bool _showRegister = false;
  bool _forceLoggedOut = false;

  Future<void> _handleLogout(CookieRequest request) async {
    setState(() => _isLoggingOut = true);

    try {
      final response = await request.logout(logoutUrl);

      // Bersihkan token dan informasi akun yang tersimpan.
      await AuthStorage.clearAuth();

      if (!mounted) return;

      setState(() {
        _forceLoggedOut = true;
        _showRegister = false;
      });

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(response['message'] ?? 'Logout berhasil!'),
            backgroundColor: const Color(0xFF264736),
          ),
        );

      setState(() {
        _showRegister = false;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal logout: $e'),
          backgroundColor: const Color(0xFF7A1A0F),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoggingOut = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();

    if (!request.loggedIn || _forceLoggedOut) {
      if (_showRegister) {
        return RegisterPage(
          onRegisterSuccess: () => setState(() => _showRegister = false),
          onSwitchToLogin: () => setState(() => _showRegister = false),
        );
      }
      return LoginPage(
        onLoginSuccess: () => setState(() {
          _forceLoggedOut = false;
        }),
        onSwitchToRegister: () => setState(() => _showRegister = true),
      );
    }

    final username = request.jsonData['username'] ?? 'User LeftOver';

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircleAvatar(
                radius: 44,
                backgroundColor: Color(0xFF335F49),
                child: Icon(Icons.person, size: 48, color: Colors.white),
              ),
              const SizedBox(height: 16),
              Text(
                username,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF15281E),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Sudah masuk ke akun LeftOver',
                style: TextStyle(fontSize: 13, color: Color(0xFF71655F)),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: 200,
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: _isLoggingOut
                      ? null
                      : () => _handleLogout(request),
                  icon: _isLoggingOut
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.logout),
                  label: const Text('Logout'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF7A1A0F),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
