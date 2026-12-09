import 'package:flutter/material.dart';
import 'package:leftover_mobile/config.dart';
import 'package:leftover_mobile/screens/login_page.dart';
import 'package:leftover_mobile/screens/register_page.dart';
import 'package:leftover_mobile/services/api_client.dart';
import 'package:leftover_mobile/services/auth_storage.dart';
import 'package:leftover_mobile/theme/app_design.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final ApiClient _apiClient = ApiClient();

  bool _isLoading = true;
  bool _isLoggingOut = false;
  bool _isLoggedIn = false;
  bool _showRegister = false;

  String _username = '';
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _apiClient.close();
    super.dispose();
  }

  // Validate the stored token and retrieve account information.
  Future<void> _loadProfile() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final token = await AuthStorage.getToken();

      if (!mounted) return;

      if (token == null || token.trim().isEmpty) {
        setState(() {
          _isLoggedIn = false;
          _username = '';
        });
        return;
      }

      final response = await _apiClient.get(mePath, authenticated: true);

      if (!mounted) return;

      if (response is! Map<String, dynamic> ||
          response['status'] != true ||
          response['user_id'] is! int ||
          response['username'] is! String) {
        throw const FormatException('Invalid account information.');
      }

      await AuthStorage.saveAuth(
        token: token,
        username: response['username'] as String,
        userId: response['user_id'] as int,
        isSuperuser: response['is_superuser'] == true,
        isStaff: response['is_staff'] == true,
      );

      if (!mounted) return;

      setState(() {
        _username = response['username'] as String;
        _isLoggedIn = true;
        _showRegister = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;

      if (e.statusCode == 401) {
        try {
          await AuthStorage.clearAuth();

          if (!mounted) return;

          setState(() {
            _isLoggedIn = false;
            _username = '';
            _showRegister = false;
          });
        } catch (_) {
          if (!mounted) return;

          setState(() {
            _errorMessage = 'Unable to clear your session. Please try again.';
          });
        }
      } else {
        setState(() {
          _errorMessage = 'Unable to load your profile. Please try again.';
        });
      }
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Unable to load your profile. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // Revoke the authentication token and clear local account data.
  Future<void> _handleLogout() async {
    if (_isLoggingOut) return;

    setState(() => _isLoggingOut = true);

    try {
      try {
        await _apiClient.post(logoutPath, authenticated: true);
      } on ApiException catch (e) {
        // An invalid token has already lost server access.
        if (e.statusCode != 401) {
          rethrow;
        }
      }

      await AuthStorage.clearAuth();

      if (!mounted) return;

      setState(() {
        _isLoggedIn = false;
        _showRegister = false;
        _username = '';
        _errorMessage = null;
      });

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Logged out successfully!'),
            backgroundColor: AppColors.forest,
          ),
        );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Unable to log out. Please try again.'),
            backgroundColor: Color(0xFF7A1A0F),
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
    // Loading state
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF335F49)),
        ),
      );
    }

    // Network or server error state
    if (_errorMessage != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profile')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.page),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 48,
                  color: Color(0xFF7A1A0F),
                ),
                const SizedBox(height: 16),
                Text(_errorMessage!, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _loadProfile,
                  child: const Text('Try Again'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Unauthenticated state
    if (!_isLoggedIn) {
      if (_showRegister) {
        return RegisterPage(
          onRegisterSuccess: () {
            setState(() => _showRegister = false);
          },
          onSwitchToLogin: () {
            setState(() => _showRegister = false);
          },
        );
      }

      return LoginPage(
        onLoginSuccess: () {
          _loadProfile();
        },
        onSwitchToRegister: () {
          setState(() => _showRegister = true);
        },
      );
    }

    // Authenticated profile
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.page),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircleAvatar(
                radius: 44,
                backgroundColor: AppColors.forest,
                child: Icon(Icons.person, size: 48, color: Colors.white),
              ),
              const SizedBox(height: 16),
              Text(
                _username,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'You are logged in to your LeftOver account.',
                textAlign: TextAlign.center,
                style: AppTextStyles.subtitle.copyWith(fontSize: 14),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: 200,
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: _isLoggingOut ? null : _handleLogout,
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
                  label: Text(_isLoggingOut ? 'Logging out...' : 'Logout'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.tomato,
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
