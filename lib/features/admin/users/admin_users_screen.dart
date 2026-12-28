import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../models/user_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../services/user_service.dart';

class AdminUsersScreen extends StatefulWidget {
  final UserService? userService;

  const AdminUsersScreen({super.key, this.userService});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  late final UserService _service = widget.userService ?? UserService();
  final TextEditingController _searchCtrl = TextEditingController();
  String _filter = 'all'; // all, admin, user, active, disabled

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  bool _isProtectedAccount(UserModel user, String? currentUid) {
    return user.isAdmin || (currentUid != null && user.uid == currentUid);
  }

  Future<void> _toggleStatus(BuildContext context, UserModel user) async {
    final messenger = ScaffoldMessenger.of(context);
    final currentUid = context.read<AuthProvider>().user?.uid;
    if (_isProtectedAccount(user, currentUid)) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Admin accounts are protected and cannot be disabled or deleted.',
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final newStatus = user.isActive ? 'disabled' : 'active';
    final action = user.isActive ? 'Disable account' : 'Activate account';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$action?'),
        content: Text(
          user.isActive
              ? 'This will prevent "${user.username}" from logging in or booking.'
              : 'Re-enable account for "${user.username}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(0, 44),
              backgroundColor: user.isActive
                  ? AppColors.error
                  : AppColors.success,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(user.isActive ? 'Disable' : 'Activate'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    try {
      await _service.setUserStatus(
        user: user,
        status: newStatus,
        currentUid: currentUid,
      );
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text('Account for ${user.username} is now $newStatus'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text('Failed to update status: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  void _showUserDetails(
    BuildContext context,
    UserModel user, {
    required bool isProtected,
    required bool isCurrentUser,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                      child: Text(
                        user.username.isNotEmpty
                            ? user.username[0].toUpperCase()
                            : '?',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppColors.gold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  user.username,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              if (isCurrentUser) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color:
                                        AppColors.gold.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color:
                                          AppColors.gold.withValues(alpha: 0.5),
                                    ),
                                  ),
                                  child: const Text(
                                    'YOU',
                                    style: TextStyle(
                                      color: AppColors.gold,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            user.email,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Divider(),
                const SizedBox(height: 12),
                _detailRow(Icons.phone_outlined, 'Phone', user.phone),
                const SizedBox(height: 10),
                _detailRow(
                  Icons.badge_outlined,
                  'Role',
                  user.role.toUpperCase(),
                  isGold: user.isAdmin,
                ),
                const SizedBox(height: 10),
                _detailRow(
                  Icons.verified_user_outlined,
                  'Status',
                  user.status.toUpperCase(),
                  isSuccess: user.isActive,
                ),
                if (user.createdAt != null) ...[
                  const SizedBox(height: 10),
                  _detailRow(
                    Icons.calendar_today_outlined,
                    'Joined',
                    AppFormat.dateTime(user.createdAt!),
                  ),
                ],
                const SizedBox(height: 24),
                if (isProtected)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.gold.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.gold.withValues(alpha: 0.45),
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.verified_user_outlined,
                          color: AppColors.gold,
                          size: 20,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Protected Admin Account — Cannot be disabled or deleted.',
                            style: TextStyle(
                              color: AppColors.goldLight,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: user.isActive
                          ? AppColors.error
                          : AppColors.success,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _toggleStatus(context, user);
                    },
                    icon: Icon(user.isActive ? Icons.block : Icons.check_circle),
                    label: Text(
                      user.isActive ? 'Disable Account' : 'Activate Account',
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _detailRow(
    IconData icon,
    String label,
    String value, {
    bool isGold = false,
    bool isSuccess = false,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.textSecondary),
        const SizedBox(width: 12),
        Text(
          '$label: ',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 14,
            color: isGold
                ? AppColors.gold
                : (isSuccess ? AppColors.success : AppColors.textPrimary),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUid = context.watch<AuthProvider>().user?.uid;

    return Column(
      children: [
        // Search and stats
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            children: [
              TextField(
                controller: _searchCtrl,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search by name, email, or phone...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() {});
                          },
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 12),
              // Filter chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _chip('All', 'all'),
                    const SizedBox(width: 8),
                    _chip('Admins', 'admin', icon: Icons.shield),
                    const SizedBox(width: 8),
                    _chip('Users', 'user', icon: Icons.person_outline),
                    const SizedBox(width: 8),
                    _chip('Active', 'active', icon: Icons.check_circle_outline),
                    const SizedBox(width: 8),
                    _chip('Disabled', 'disabled', icon: Icons.block),
                  ],
                ),
              ),
            ],
          ),
        ),

        // User list
        Expanded(
          child: StreamBuilder<List<UserModel>>(
            stream: _service.watchUsers(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return EmptyState(
                  icon: Icons.error_outline,
                  title: 'Users unavailable',
                  message: '${snapshot.error}',
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              var users = snapshot.data!;

              // Apply Search
              final q = _searchCtrl.text.trim().toLowerCase();
              if (q.isNotEmpty) {
                users = users.where((u) {
                  return u.username.toLowerCase().contains(q) ||
                      u.email.toLowerCase().contains(q) ||
                      u.phone.contains(q);
                }).toList();
              }

              // Apply Filter
              if (_filter == 'admin') {
                users = users.where((u) => u.isAdmin).toList();
              } else if (_filter == 'user') {
                users = users.where((u) => !u.isAdmin).toList();
              } else if (_filter == 'active') {
                users = users.where((u) => u.isActive).toList();
              } else if (_filter == 'disabled') {
                users = users.where((u) => !u.isActive).toList();
              }

              if (users.isEmpty) {
                return const EmptyState(
                  icon: Icons.people_outline,
                  title: 'No accounts found',
                  message: 'Try clearing your search or filters.',
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                itemCount: users.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final user = users[index];
                  final isCurrentUser =
                      currentUid != null && user.uid == currentUid;
                  final isProtected = _isProtectedAccount(user, currentUid);

                  return Card(
                    color: AppColors.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: user.isAdmin
                            ? AppColors.gold.withValues(alpha: 0.35)
                            : AppColors.outline,
                      ),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      leading: CircleAvatar(
                        radius: 22,
                        backgroundColor: user.isAdmin
                            ? AppColors.gold.withValues(alpha: 0.2)
                            : AppColors.primary.withValues(alpha: 0.15),
                        child: Text(
                          user.username.isNotEmpty
                              ? user.username[0].toUpperCase()
                              : '?',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: user.isAdmin
                                ? AppColors.gold
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(
                              user.username,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          if (isCurrentUser) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color:
                                      AppColors.primary.withValues(alpha: 0.5),
                                ),
                              ),
                              child: const Text(
                                'YOU',
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                          if (user.isAdmin)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.gold.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColors.gold.withValues(alpha: 0.4),
                                ),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.shield,
                                    size: 11,
                                    color: AppColors.gold,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'ADMIN',
                                    style: TextStyle(
                                      color: AppColors.gold,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.email,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Text(
                                  user.phone,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: user.isActive
                                        ? AppColors.success
                                        : AppColors.error,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  user.isActive ? 'Active' : 'Disabled',
                                  style: TextStyle(
                                    color: user.isActive
                                        ? AppColors.success
                                        : AppColors.error,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      trailing: PopupMenuButton<String>(
                        icon: const Icon(Icons.more_vert),
                        onSelected: (val) {
                          if (val == 'details') {
                            _showUserDetails(
                              context,
                              user,
                              isProtected: isProtected,
                              isCurrentUser: isCurrentUser,
                            );
                          } else if (val == 'status') {
                            _toggleStatus(context, user);
                          }
                        },
                        itemBuilder: (ctx) => [
                          const PopupMenuItem(
                            value: 'details',
                            child: Row(
                              children: [
                                Icon(Icons.info_outline, size: 18),
                                SizedBox(width: 10),
                                Text('View Details'),
                              ],
                            ),
                          ),
                          if (isProtected)
                            const PopupMenuItem(
                              enabled: false,
                              value: 'protected',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.lock_outline,
                                    size: 18,
                                    color: AppColors.gold,
                                  ),
                                  SizedBox(width: 10),
                                  Text(
                                    'Protected Account',
                                    style: TextStyle(color: AppColors.gold),
                                  ),
                                ],
                              ),
                            )
                          else
                            PopupMenuItem(
                              value: 'status',
                              child: Row(
                                children: [
                                  Icon(
                                    user.isActive
                                        ? Icons.block
                                        : Icons.check_circle,
                                    size: 18,
                                    color: user.isActive
                                        ? AppColors.error
                                        : AppColors.success,
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    user.isActive
                                        ? 'Disable Account'
                                        : 'Activate Account',
                                    style: TextStyle(
                                      color: user.isActive
                                          ? AppColors.error
                                          : AppColors.success,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      onTap: () => _showUserDetails(
                        context,
                        user,
                        isProtected: isProtected,
                        isCurrentUser: isCurrentUser,
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _chip(String label, String value, {IconData? icon}) {
    final selected = _filter == value;
    return FilterChip(
      selected: selected,
      showCheckmark: false,
      avatar: icon != null
          ? Icon(
              icon,
              size: 14,
              color: selected ? Colors.black : AppColors.textSecondary,
            )
          : null,
      label: Text(label),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
        color: selected ? Colors.black : AppColors.textPrimary,
      ),
      backgroundColor: AppColors.surfaceHigh,
      selectedColor: AppColors.gold,
      side: BorderSide(color: selected ? AppColors.gold : AppColors.outline),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      onSelected: (_) => setState(() => _filter = value),
    );
  }
}
