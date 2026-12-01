import 'package:flutter/material.dart';

import '../../models/bconnect_user.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../auth/login_screen.dart';
import 'my_businesses_screen.dart';

class ProfileScreen extends StatefulWidget {
  final ApiService? apiService;
  final AuthService? authService;

  const ProfileScreen({super.key, this.apiService, this.authService});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final ApiService _apiService;
  late final AuthService _authService;

  BConnectUser? _user;

  String? _cognitoName;
  String? _cognitoEmail;

  bool _isLoading = true;
  bool _isLoggingOut = false;

  @override
  void initState() {
    super.initState();

    _apiService = widget.apiService ?? ApiService();
    _authService = widget.authService ?? AuthService();

    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final user = await _apiService.getCurrentUser();
      final attributes = await _authService.getUserAttributes();

      if (!mounted) {
        return;
      }

      setState(() {
        _user = user;
        _cognitoName = attributes['name'];
        _cognitoEmail = attributes['email'];
        _isLoading = false;
      });

      debugPrint('Profile loaded successfully.');
      debugPrint('Cognito name: $_cognitoName');
      debugPrint('Cognito email: $_cognitoEmail');
      debugPrint('BConnect role: ${user.role}');
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          key: Key('profileLoadErrorSnackBar'),
          content: Text('Unable to load your profile.'),
          behavior: SnackBarBehavior.floating,
        ),
      );

      debugPrint('Profile loading error: $e');
    }
  }

  Future<void> _logout() async {
    if (_isLoggingOut) {
      return;
    }

    setState(() {
      _isLoggingOut = true;
    });

    try {
      await _authService.signOut();

      if (!mounted) {
        return;
      }

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoggingOut = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          key: Key('profileLogoutErrorSnackBar'),
          content: Text('Unable to log out. Please try again.'),
          behavior: SnackBarBehavior.floating,
        ),
      );

      debugPrint('Logout error: $e');
    }
  }

  String _displayName() {
    if (_cognitoName != null && _cognitoName!.trim().isNotEmpty) {
      return _cognitoName!.trim();
    }

    if (_user?.name != null && _user!.name!.trim().isNotEmpty) {
      return _user!.name!.trim();
    }

    if (_cognitoEmail != null && _cognitoEmail!.trim().isNotEmpty) {
      return _cognitoEmail!.trim();
    }

    if (_user?.email != null && _user!.email!.trim().isNotEmpty) {
      return _user!.email!.trim();
    }

    return 'BConnect User';
  }

  String _displayEmail() {
    if (_cognitoEmail != null && _cognitoEmail!.trim().isNotEmpty) {
      return _cognitoEmail!.trim();
    }

    if (_user?.email != null && _user!.email!.trim().isNotEmpty) {
      return _user!.email!.trim();
    }

    return 'Email not available';
  }

  String _initial() {
    final name = _displayName().trim();

    if (name.isEmpty) {
      return 'U';
    }

    return name.substring(0, 1).toUpperCase();
  }

  Future<void> _openMyBusinesses() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const MyBusinessesScreen()),
    );

    // Refresh profile when returning from My Businesses.
    if (mounted) {
      _loadProfile();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('profileScreen'),
      backgroundColor: AppColors.background,

      appBar: AppBar(
        title: const Text(
          'Profile',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        backgroundColor: AppColors.background,
        elevation: 0,
      ),

      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                key: Key('profileLoadingIndicator'),
                color: AppColors.primary,
              ),
            )
          : RefreshIndicator(
              key: const Key('profileRefreshIndicator'),
              onRefresh: _loadProfile,

              child: SingleChildScrollView(
                key: const Key('profileScrollView'),
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),

                child: Column(
                  children: [
                    // ==========================================
                    // PROFILE HEADER
                    // ==========================================

                    Container(
                      key: const Key('profileHeader'),
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),

                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.border),
                      ),

                      child: Column(
                        children: [
                          CircleAvatar(
                            key: const Key('profileAvatar'),
                            radius: 42,
                            backgroundColor: AppColors.primary,

                            child: Text(
                              _initial(),
                              key: const Key('profileAvatarInitial'),

                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 30,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),

                          const SizedBox(height: 14),

                          Text(
                            _displayName(),
                            key: const Key('profileName'),
                            textAlign: TextAlign.center,

                            style: const TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),

                          const SizedBox(height: 5),

                          Text(
                            _displayEmail(),
                            key: const Key('profileEmail'),
                            textAlign: TextAlign.center,

                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),

                          const SizedBox(height: 14),

                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 7,
                            ),

                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(20),
                            ),

                            child: Text(
                              _user?.role ?? 'USER',
                              key: const Key('profileRole'),

                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // ==========================================
                    // ACCOUNT INFORMATION
                    // ==========================================
                    const Align(
                      alignment: Alignment.centerLeft,

                      child: Text(
                        'Account Information',

                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    _ProfileInfoTile(
                      key: const Key('profileNameTile'),
                      icon: Icons.person_outline,
                      title: 'Name',
                      value: _displayName(),
                    ),

                    _ProfileInfoTile(
                      key: const Key('profileEmailTile'),
                      icon: Icons.email_outlined,
                      title: 'Email',
                      value: _displayEmail(),
                    ),

                    _ProfileInfoTile(
                      key: const Key('profileCityTile'),
                      icon: Icons.location_on_outlined,
                      title: 'City',
                      value: _user?.city ?? 'Not provided',
                    ),

                    _ProfileInfoTile(
                      key: const Key('profileAccountTypeTile'),
                      icon: Icons.badge_outlined,
                      title: 'Account Type',
                      value: _user?.role ?? 'USER',
                    ),

                    const SizedBox(height: 20),

                    // ==========================================
                    // ACCOUNT ACTIONS
                    // ==========================================
                    Card(
                      elevation: 0,
                      color: Colors.white,

                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),

                        side: const BorderSide(color: AppColors.border),
                      ),

                      child: Column(
                        children: [
                          // MY BUSINESSES

                          ListTile(
                            key: const Key('profileMyBusinessesButton'),

                            leading: const Icon(
                              Icons.storefront_outlined,
                              color: AppColors.primary,
                            ),

                            title: const Text(
                              'My Businesses',

                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),

                            subtitle: const Text(
                              'View and manage your businesses',

                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),

                            trailing: const Icon(
                              Icons.chevron_right,
                              color: AppColors.textSecondary,
                            ),

                            onTap: _openMyBusinesses,
                          ),

                          const Divider(height: 1, color: AppColors.border),

                          // EDIT PROFILE
                          ListTile(
                            key: const Key('profileEditButton'),

                            leading: const Icon(
                              Icons.edit_outlined,
                              color: AppColors.primary,
                            ),

                            title: const Text(
                              'Edit Profile',

                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),

                            trailing: const Icon(
                              Icons.chevron_right,
                              color: AppColors.textSecondary,
                            ),

                            onTap: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  key: Key('profileEditMessageSnackBar'),

                                  content: Text(
                                    'Edit Profile will be added next.',
                                  ),

                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            },
                          ),

                          const Divider(height: 1, color: AppColors.border),

                          // LOG OUT
                          ListTile(
                            key: const Key('profileLogoutButton'),

                            leading: const Icon(
                              Icons.logout,
                              color: AppColors.primary,
                            ),

                            title: const Text(
                              'Log out',

                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),

                            trailing: _isLoggingOut
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,

                                    child: CircularProgressIndicator(
                                      key: Key('profileLogoutLoadingIndicator'),
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(
                                    Icons.chevron_right,
                                    color: AppColors.textSecondary,
                                  ),

                            onTap: _isLoggingOut ? null : _logout,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 30),

                    Text(
                      'Sahyadri BConnect',

                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary.withValues(alpha: 0.8),
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      'Connecting local businesses',

                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

// ================================================================
// PROFILE INFO TILE
// ================================================================

class _ProfileInfoTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const _ProfileInfoTile({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      color: Colors.white,

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),

        side: const BorderSide(color: AppColors.border),
      ),

      child: ListTile(
        leading: Container(
          width: 42,
          height: 42,

          decoration: BoxDecoration(
            color: AppColors.teal.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(12),
          ),

          child: Icon(icon, color: AppColors.teal),
        ),

        title: Text(
          title,

          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),

        subtitle: Padding(
          padding: const EdgeInsets.only(top: 3),

          child: Text(
            value,

            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
