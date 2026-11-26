import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../models/user_model.dart';
import '../../repositories/auth_provider.dart';
import 'create_user_dialog.dart';
import '../common/branding_footer.dart';

class UserManagementScreen extends ConsumerWidget {
  const UserManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usersAsync = ref.watch(usersListProvider);
    final currentUser = ref.watch(authProvider).currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.manage_accounts, color: AppColors.primaryGold),
            SizedBox(width: 10),
            Text('Staff & User Management', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Users',
            onPressed: () => ref.invalidate(usersListProvider),
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.bgDark,
        foregroundColor: AppColors.primaryGold,
        icon: const Icon(Icons.person_add),
        label: const Text('NEW STAFF USER', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
        onPressed: () {
          showDialog(
            context: context,
            builder: (context) => const CreateUserDialog(),
          );
        },
      ),
      body: Column(
        children: [
          // Info banner
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            color: Colors.white,
            child: Row(
              children: [
                const Icon(Icons.shield, color: AppColors.primaryGold, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Role-Based Staff Access: Operators have inward & label print access; Admins have billing and center settings access.',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Users List
          Expanded(
            child: usersAsync.when(
              data: (users) {
                if (users.isEmpty) {
                  return const Center(child: Text('No users found.'));
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: users.length,
                  separatorBuilder: (context, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final user = users[index];
                    final isCurrent = currentUser?.id == user.id;

                    Color roleColor;
                    if (user.isDeveloper) {
                      roleColor = Colors.cyan.shade700;
                    } else if (user.isAdmin) {
                      roleColor = AppColors.darkGold;
                    } else {
                      roleColor = Colors.blue.shade700;
                    }

                    return Card(
                      elevation: 1,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        leading: CircleAvatar(
                          backgroundColor: roleColor.withValues(alpha: 0.15),
                          child: Icon(
                            user.isDeveloper ? Icons.admin_panel_settings : (user.isAdmin ? Icons.shield : Icons.badge),
                            color: roleColor,
                          ),
                        ),
                        title: Row(
                          children: [
                            Text(
                              user.displayName,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                            if (isCurrent) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.green.shade100,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  'YOU',
                                  style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.green.shade900),
                                ),
                              ),
                            ],
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: roleColor.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: roleColor.withValues(alpha: 0.4)),
                              ),
                              child: Text(
                                user.role.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: roleColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'Username: @${user.username}  •  Phone: ${user.phone ?? "N/A"}  •  Status: ${user.isActive ? "Active" : "Disabled"}',
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Active Switch
                            if (!user.isDeveloper) ...[
                              Switch(
                                value: user.isActive,
                                activeThumbColor: Colors.green,
                                onChanged: (val) async {
                                  await ref.read(userRepoProvider).toggleUserActive(user.id, val);
                                  ref.invalidate(usersListProvider);
                                },
                              ),
                              const SizedBox(width: 8),
                            ],

                            // Edit Button
                            IconButton(
                              icon: const Icon(Icons.edit_outlined, size: 20),
                              tooltip: 'Edit User',
                              onPressed: () {
                                showDialog(
                                  context: context,
                                  builder: (context) => CreateUserDialog(userToEdit: user),
                                );
                              },
                            ),

                            // Delete Button
                            if (user.id != 'usr_dev' && user.id != 'usr_admin')
                              IconButton(
                                icon: const Icon(Icons.delete_outline, size: 20, color: Colors.red),
                                tooltip: 'Delete User',
                                onPressed: () async {
                                  final confirm = await showDialog<bool>(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      title: const Text('Delete User Account?'),
                                      content: Text('Are you sure you want to delete user @${user.username}?'),
                                      actions: [
                                        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                                        ElevatedButton(
                                          style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                                          onPressed: () => Navigator.pop(context, true),
                                          child: const Text('Delete', style: TextStyle(color: Colors.white)),
                                        ),
                                      ],
                                    ),
                                  );

                                  if (confirm == true) {
                                    await ref.read(userRepoProvider).deleteUser(user.id);
                                    ref.invalidate(usersListProvider);
                                  }
                                },
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
          ),

          const BrandingFooter(),
        ],
      ),
    );
  }
}
