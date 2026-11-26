import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../models/user_model.dart';
import '../../repositories/auth_provider.dart';

class CreateUserDialog extends ConsumerStatefulWidget {
  final UserModel? userToEdit;

  const CreateUserDialog({super.key, this.userToEdit});

  @override
  ConsumerState<CreateUserDialog> createState() => _CreateUserDialogState();
}

class _CreateUserDialogState extends ConsumerState<CreateUserDialog> {
  final _formKey = GlobalKey<FormState>();
  final _displayNameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();

  String _role = 'operator';
  bool _isActive = true;
  bool _obscurePassword = true;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    if (widget.userToEdit != null) {
      final u = widget.userToEdit!;
      _displayNameController.text = u.displayName;
      _usernameController.text = u.username;
      _phoneController.text = u.phone ?? '';
      _role = u.role;
      _isActive = u.isActive;
    }
  }

  @override
  void dispose() {
    _displayNameController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final repo = ref.read(userRepoProvider);
      final isEdit = widget.userToEdit != null;

      if (isEdit) {
        final updated = widget.userToEdit!.copyWith(
          displayName: _displayNameController.text.trim(),
          phone: _phoneController.text.trim(),
          role: _role,
          isActive: _isActive,
          passwordHash: _passwordController.text.trim().isNotEmpty
              ? _passwordController.text.trim()
              : widget.userToEdit!.passwordHash,
        );
        await repo.updateUser(updated);
      } else {
        final newUser = UserModel(
          id: '',
          username: _usernameController.text.trim(),
          displayName: _displayNameController.text.trim(),
          role: _role,
          passwordHash: _passwordController.text.trim(),
          phone: _phoneController.text.trim(),
          isActive: _isActive,
          createdAt: DateTime.now(),
        );
        await repo.createUser(newUser);
      }

      ref.invalidate(usersListProvider);

      if (mounted) {
        Navigator.of(context).pop(true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isEdit ? 'User updated successfully!' : 'New user created successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      setState(() => _errorMessage = e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.userToEdit != null;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 480,
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryGold.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.person_add, color: AppColors.darkGold, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    isEdit ? 'Edit Staff Account' : 'Create New Staff Account',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.bgDark),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 16),

              if (_errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Text(_errorMessage!, style: const TextStyle(color: Colors.red, fontSize: 12)),
                ),
                const SizedBox(height: 14),
              ],

              // Full Name
              TextFormField(
                controller: _displayNameController,
                decoration: const InputDecoration(
                  labelText: 'Staff Full Name *',
                  hintText: 'e.g. Ramesh Patil',
                  prefixIcon: Icon(Icons.badge),
                  isDense: true,
                ),
                validator: (val) => val == null || val.trim().isEmpty ? 'Please enter staff name' : null,
              ),
              const SizedBox(height: 12),

              // Username
              TextFormField(
                controller: _usernameController,
                enabled: !isEdit,
                decoration: InputDecoration(
                  labelText: 'Username (Login ID) *',
                  hintText: 'e.g. ramesh or op1',
                  prefixIcon: const Icon(Icons.alternate_email),
                  isDense: true,
                  helperText: isEdit ? 'Username cannot be modified once created' : null,
                ),
                validator: (val) => val == null || val.trim().isEmpty ? 'Please enter username' : null,
              ),
              const SizedBox(height: 12),

              // Role
              DropdownButtonFormField<String>(
                value: _role,
                decoration: const InputDecoration(
                  labelText: 'Staff Role *',
                  prefixIcon: Icon(Icons.security),
                  isDense: true,
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'operator',
                    child: Text('Operator (Inward, HUID Mapping & Printing)'),
                  ),
                  DropdownMenuItem(
                    value: 'admin',
                    child: Text('Center Admin (Full Access, Billing, Settings)'),
                  ),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _role = val);
                },
              ),
              const SizedBox(height: 12),

              // Password
              TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  labelText: isEdit ? 'Change Password / PIN (Leave blank to keep)' : 'Password / PIN *',
                  hintText: 'Enter password or 4-digit PIN',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility, size: 20),
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                  ),
                  isDense: true,
                ),
                validator: (val) {
                  if (!isEdit && (val == null || val.trim().isEmpty)) {
                    return 'Please enter a password or PIN';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),

              // Phone
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone Number (Optional)',
                  hintText: 'e.g. 9876543210',
                  prefixIcon: Icon(Icons.phone),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 12),

              // Active Switch
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Account Active:', style: TextStyle(fontWeight: FontWeight.bold)),
                  Switch(
                    value: _isActive,
                    activeThumbColor: Colors.green,
                    onChanged: (val) => setState(() => _isActive = val),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    icon: _isSaving
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Icon(Icons.check),
                    label: Text(isEdit ? 'Save Changes' : 'Create User'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.bgDark,
                      foregroundColor: AppColors.primaryGold,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    ),
                    onPressed: _isSaving ? null : _submit,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
