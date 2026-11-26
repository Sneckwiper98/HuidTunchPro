import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../repositories/auth_provider.dart';
import '../lots/lot_list_screen.dart';
import '../developer/developer_dashboard_screen.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Staff Form
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscureStaffPass = true;

  // Developer Form
  final _devPinController = TextEditingController();
  bool _obscureDevPin = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _devPinController.dispose();
    super.dispose();
  }

  Future<void> _handleStaffLogin() async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text.trim();

    if (username.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter both username and password.')),
      );
      return;
    }

    final success = await ref.read(authProvider.notifier).login(username, password);
    if (success && mounted) {
      final auth = ref.read(authProvider);
      if (auth.isDeveloper) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const DeveloperDashboardScreen()),
        );
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const LotListScreen()),
        );
      }
    }
  }

  Future<void> _handleDevLogin() async {
    final pin = _devPinController.text.trim();
    if (pin.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter Developer Master PIN.')),
      );
      return;
    }

    final success = await ref.read(authProvider.notifier).developerLogin(pin);
    if (success && mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const DeveloperDashboardScreen()),
      );
    }
  }

  void _fillQuickCredentials(String username, String password) {
    setState(() {
      _usernameController.text = username;
      _passwordController.text = password;
    });
    _handleStaffLogin();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A), // Dark slate premium background
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Container(
            width: 480,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Top Header with Gold Gradient & Logo
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
                  decoration: const BoxDecoration(
                    color: AppColors.bgDark,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(20),
                      topRight: Radius.circular(20),
                    ),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 68,
                        height: 68,
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.primaryGold, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primaryGold.withValues(alpha: 0.4),
                              blurRadius: 12,
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: Image.asset(AppBranding.appLogoPath, fit: BoxFit.cover),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'HUID & Tunch Print Pro',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Secured & Developed by ',
                            style: TextStyle(color: Colors.white60, fontSize: 11),
                          ),
                          Text(
                            AppBranding.ownerName,
                            style: const TextStyle(
                              color: AppColors.primaryGold,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Tabs: Staff vs Developer
                Container(
                  color: Colors.grey.shade100,
                  child: TabBar(
                    controller: _tabController,
                    indicatorColor: AppColors.primaryGold,
                    indicatorWeight: 3,
                    labelColor: AppColors.bgDark,
                    unselectedLabelColor: Colors.grey.shade600,
                    labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    tabs: const [
                      Tab(
                        icon: Icon(Icons.badge_outlined, size: 20),
                        text: 'Staff & Admin Login',
                      ),
                      Tab(
                        icon: Icon(Icons.admin_panel_settings_outlined, size: 20),
                        text: 'Developer Console',
                      ),
                    ],
                  ),
                ),

                // Error Message if any
                if (authState.errorMessage != null)
                  Container(
                    margin: const EdgeInsets.only(top: 16, left: 24, right: 24),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline, color: Colors.red, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            authState.errorMessage!,
                            style: const TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Forms TabView
                SizedBox(
                  height: 360,
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      // Tab 1: Staff & Admin Login
                      _buildStaffForm(authState.isLoading),

                      // Tab 2: Developer Master Login
                      _buildDeveloperForm(authState.isLoading),
                    ],
                  ),
                ),

                const Divider(height: 1),

                // Footer Note
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'Offline First Desktop Architecture • 100% Data Confidentiality',
                    style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStaffForm(bool isLoading) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _usernameController,
            decoration: const InputDecoration(
              labelText: 'Username or Phone',
              hintText: 'e.g. admin or operator',
              prefixIcon: Icon(Icons.person_outline),
              isDense: true,
            ),
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _passwordController,
            obscureText: _obscureStaffPass,
            decoration: InputDecoration(
              labelText: 'Password / PIN',
              hintText: 'Enter password or 4-digit PIN',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                icon: Icon(_obscureStaffPass ? Icons.visibility_off : Icons.visibility, size: 20),
                onPressed: () => setState(() => _obscureStaffPass = !_obscureStaffPass),
              ),
              isDense: true,
            ),
            onSubmitted: (_) => _handleStaffLogin(),
          ),
          const SizedBox(height: 20),

          // Login Button
          SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              icon: isLoading
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.login),
              label: Text(isLoading ? 'Authenticating...' : 'Sign In to Center Station', style: const TextStyle(fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.bgDark,
                foregroundColor: AppColors.primaryGold,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: isLoading ? null : _handleStaffLogin,
            ),
          ),

          const SizedBox(height: 16),

          // Quick Access Demo Chips
          const Text(
            'Quick Sign-in (Demo / Default Accounts):',
            style: TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.admin_panel_settings, size: 14),
                  label: const Text('Admin (admin/admin123)', style: TextStyle(fontSize: 11)),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                  onPressed: () => _fillQuickCredentials('admin', 'admin123'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.print, size: 14),
                  label: const Text('Operator (1234)', style: TextStyle(fontSize: 11)),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                  onPressed: () => _fillQuickCredentials('operator', '1234'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDeveloperForm(bool isLoading) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blueGrey.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.blueGrey.shade200),
            ),
            child: Row(
              children: [
                const Icon(Icons.security, color: Colors.blueGrey, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Master Developer Console for software distribution, client licensing & machine HWID locking.',
                    style: TextStyle(fontSize: 11, color: Colors.blueGrey.shade800),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          TextField(
            controller: _devPinController,
            obscureText: _obscureDevPin,
            keyboardType: TextInputType.text,
            decoration: InputDecoration(
              labelText: 'Master Developer Key or PIN',
              hintText: 'Enter Master PIN (9326) or Key',
              prefixIcon: const Icon(Icons.vpn_key),
              suffixIcon: IconButton(
                icon: Icon(_obscureDevPin ? Icons.visibility_off : Icons.visibility, size: 20),
                onPressed: () => setState(() => _obscureDevPin = !_obscureDevPin),
              ),
              isDense: true,
            ),
            onSubmitted: (_) => _handleDevLogin(),
          ),
          const SizedBox(height: 24),

          // Dev Login Button
          SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              icon: isLoading
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.shield),
              label: Text(isLoading ? 'Verifying Developer Key...' : 'Unlock Developer Dashboard', style: const TextStyle(fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F172A),
                foregroundColor: Colors.cyanAccent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: isLoading ? null : _handleDevLogin,
            ),
          ),

          const SizedBox(height: 16),
          Center(
            child: Text(
              'Default Master PIN: 9326 (iSecure Systems Developer)',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600, fontStyle: FontStyle.italic),
            ),
          ),
        ],
      ),
    );
  }
}
