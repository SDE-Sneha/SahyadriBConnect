import 'package:amplify_flutter/amplify_flutter.dart';
import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

import '../../services/auth_service.dart';
import '../../services/api_service.dart';
import '../../services/mcp_service.dart';

import '../business/business_list_screen.dart';
import '../business/add_business_screen.dart';
import '../mcp/mcp_demo_screen.dart';
import '../auth/login_screen.dart';
import '../profile/profile_screen.dart';

import './widgets/ai_search_card.dart';
import './widgets/home_search.dart';
import './widgets/category_section.dart';
import './widgets/popular_businesses.dart';
import './widgets/home_header.dart';

class HomeScreen extends StatefulWidget {
  final AuthService? authService;
  final ApiService? apiService;
  final McpService? mcpService;

  const HomeScreen({
    super.key,
    this.authService,
    this.apiService,
    this.mcpService,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedIndex = 0;

  late final AuthService _authService;

  bool _isLoggingOut = false;

  @override
  void initState() {
    super.initState();

    _authService = widget.authService ?? AuthService();
  }

  void _onBottomNavTap(int index) {
    setState(() {
      selectedIndex = index;
    });

    switch (index) {
      case 1:
        _openBusinessList();
        break;

      case 2:
        _openAddBusiness();
        break;

      case 3:
        _showProfileMenu();
        break;
    }
  }

  // ================================================================
  // BUSINESS LIST NAVIGATION
  // ================================================================

  void _openBusinessList() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BusinessListScreen(apiService: widget.apiService),
      ),
    );
  }

  // ================================================================
  // ADD BUSINESS NAVIGATION
  // ================================================================

  void _openAddBusiness() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddBusinessScreen(apiService: widget.apiService),
      ),
    );
  }

  // ================================================================
  // MCP / AI NAVIGATION
  // ================================================================

  void _openAi() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => McpDemoScreen(mcpService: widget.mcpService),
      ),
    );
  }

  // ================================================================
  // LOGOUT
  // ================================================================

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
    } on AuthException catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoggingOut = false;
      });

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(e.message),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoggingOut = false;
      });

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Unable to log out. Please try again.'),
            behavior: SnackBarBehavior.floating,
          ),
        );

      safePrint('Unexpected logout error: $e');
    }
  }

  // ================================================================
  // PROFILE MENU
  // ================================================================
  void _showProfileMenu() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (_) {
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            key: const Key('profileMenu'),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircleAvatar(
                  radius: 32,
                  backgroundColor: AppColors.primary,
                  child: Icon(Icons.person, color: Colors.white, size: 32),
                ),

                const SizedBox(height: 12),

                const Text(
                  'My Account',
                  key: Key('profileMenuTitle'),
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),

                const SizedBox(height: 20),

                ListTile(
                  key: const Key('profileMenuItem'),
                  leading: const Icon(
                    Icons.person_outline,
                    color: AppColors.primary,
                  ),
                  title: const Text('Profile'),
                  trailing: const Icon(
                    Icons.chevron_right,
                    color: AppColors.textSecondary,
                  ),
                  onTap: () {
                    Navigator.pop(context);

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ProfileScreen(
                          apiService: widget.apiService,
                          authService: _authService,
                        ),
                      ),
                    );
                  },
                ),

                ListTile(
                  key: const Key('logoutButton'),
                  leading: const Icon(Icons.logout, color: AppColors.primary),
                  title: const Text('Log out'),
                  trailing: _isLoggingOut
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            key: Key('logoutLoadingIndicator'),
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(
                          Icons.chevron_right,
                          color: AppColors.textSecondary,
                        ),
                  onTap: _isLoggingOut
                      ? null
                      : () {
                          Navigator.pop(context);
                          _logout();
                        },
                ),

                const SizedBox(height: 10),
              ],
            ),
          ),
        );
      },
    );
  }

  // ================================================================
  // BOTTOM NAVIGATION
  // ================================================================

  Widget _buildBottomNavigation() {
    return NavigationBar(
      key: const Key('homeBottomNavigation'),
      selectedIndex: selectedIndex,
      onDestinationSelected: _onBottomNavTap,
      backgroundColor: Colors.white,

      indicatorColor: AppColors.primary.withValues(alpha: 0.12),

      destinations: const [
        NavigationDestination(
          key: Key('navHome'),
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: 'Home',
        ),

        NavigationDestination(
          key: Key('navBusinesses'),
          icon: Icon(Icons.search_outlined),
          selectedIcon: Icon(Icons.search),
          label: 'Explore',
        ),

        NavigationDestination(
          key: Key('navAddBusiness'),
          icon: Icon(Icons.add_business_outlined),
          selectedIcon: Icon(Icons.add_business),
          label: 'Add',
        ),

        NavigationDestination(
          key: Key('navProfile'),
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(Icons.person),
          label: 'Profile',
        ),
      ],
    );
  }

  // ================================================================
  // HOME SCREEN UI
  // ================================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('homeScreen'),
      backgroundColor: AppColors.background,

      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),

            child: SingleChildScrollView(
              key: const Key('homeScrollView'),

              padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  HomeHeader(onProfileTap: _showProfileMenu),

                  const SizedBox(height: 24),

                  const HomeSearch(),

                  const SizedBox(height: 30),

                  CategorySection(onSeeAll: _openBusinessList),

                  const SizedBox(height: 30),

                  PopularBusinesses(apiService: widget.apiService),

                  const SizedBox(height: 20),

                  AiSearchCard(onTap: _openAi),

                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),
        ),
      ),

      bottomNavigationBar: _buildBottomNavigation(),
    );
  }
}
