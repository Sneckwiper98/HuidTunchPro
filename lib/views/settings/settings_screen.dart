import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import 'user_settings_tab.dart';
import 'developer_settings_tab.dart';
import '../common/branding_footer.dart';

class SettingsScreen extends StatefulWidget {
  final int initialIndex;

  const SettingsScreen({super.key, this.initialIndex = 0});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialIndex,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.settings, color: AppColors.primaryGold, size: 22),
            SizedBox(width: 10),
            Text(
              'Control Center & Configuration',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
            ),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.primaryGold,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
          tabs: const [
            Tab(
              icon: Icon(Icons.storefront),
              text: 'Center Profile & Tally Settings (User)',
            ),
            Tab(
              icon: Icon(Icons.shield_outlined),
              text: 'Developer & Reseller Console (iSecure Systems)',
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: const [
                UserSettingsTab(),
                DeveloperSettingsTab(),
              ],
            ),
          ),
          const BrandingFooter(),
        ],
      ),
    );
  }
}
