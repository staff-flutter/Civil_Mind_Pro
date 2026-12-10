import 'package:flutter/material.dart';

import '../app_state.dart';
import '../theme/app_theme.dart';
import '../user_role.dart';
import '../widgets/add_user_dailog.dart';

class UsersPage extends StatefulWidget {
  final AppState appState;
  const UsersPage({super.key, required this.appState});

  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
  @override
  void initState() {
    super.initState();
    // Kick off the initial load. AppState should call notifyListeners()
    // when this resolves; wrap UsersPage in an AnimatedBuilder /
    // ListenableBuilder further up the tree (or however you already
    // rebuild on appState changes) so this page reflects the result.
    widget.appState.fetchUsers();
  }

  AppState get appState => widget.appState;

  Future<void> _refresh() => appState.fetchUsers();

  Color _badgeBg(UserRole role) {
    switch (role) {
      case UserRole.admin:
        return AppColors.blueTint;
      case UserRole.manager:
        return AppColors.purpleTint;
      case UserRole.designer:
        return AppColors.accentTint;
      case UserRole.billing:
        return AppColors.amberTint;
      case UserRole.client:
        return const Color(0xFFEEF0F3);
    }
  }

  Color _badgeFg(UserRole role) {
    switch (role) {
      case UserRole.admin:
        return AppColors.blueText;
      case UserRole.manager:
        return AppColors.purpleText;
      case UserRole.designer:
        return AppColors.accentDark;
      case UserRole.billing:
        return AppColors.amberText;
      case UserRole.client:
        return const Color(0xFF556070);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
        animation: appState,
        builder: (context, _) {
          final users = appState.users;
          return RefreshIndicator(
              onRefresh: _refresh,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('User Management',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text(
                        "${users.length} team member${users.length == 1 ? '' : 's'} · deactivated users can't log in",
                        style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh',
                  onPressed: appState.isLoadingUsers ? null : () => appState.fetchUsers(),
                  icon: const Icon(Icons.refresh, size: 20),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: () => showAddUserDialog(context, appState),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add User'),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // if (appState.usersError != null)
            //   Container(
            //     margin: const EdgeInsets.only(bottom: 12),
            //     padding: const EdgeInsets.all(12),
            //     decoration: BoxDecoration(
            //       color: const Color(0xFFFDECEC),
            //       border: Border.all(color: const Color(0xFFF3B7B7)),
            //       borderRadius: BorderRadius.circular(8),
            //     ),
            //     child: Row(
            //       children: [
            //         const Icon(Icons.error_outline, size: 18, color: Color(0xFFB3261E)),
            //         const SizedBox(width: 8),
            //         Expanded(
            //           child: Text(
            //             appState.usersError!,
            //             style: const TextStyle(color: Color(0xFFB3261E), fontSize: 13),
            //           ),
            //         ),
            //       ],
            //     ),
            //   ),

            Container(
              decoration: BoxDecoration(
                color: AppColors.card,
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(10),
              ),
              clipBehavior: Clip.antiAlias,
              child: appState.isLoadingUsers && users.isEmpty
                  ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              )
                  : SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 850),
                  child: SizedBox(
                    width: 850,
                    child: Column(
                      children: [
                        _headerRow(),
                        for (int i = 0; i < users.length; i++)
                          _userRow(context, users[i], isLast: i == users.length - 1),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
              ),
          );
        },
    );
  }

  Widget _headerRow() {
    const style = TextStyle(
      fontSize: 10.5,
      fontWeight: FontWeight.bold,
      letterSpacing: 0.5,
      color: AppColors.textMuted,
    );
    return Container(
      color: const Color(0xFFFAFBFC),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
      child: const Row(
        children: [
          SizedBox(width: 150, child: Text('NAME', style: style)),
          SizedBox(width: 190, child: Text('EMAIL', style: style)),
          SizedBox(width: 110, child: Text('ROLE', style: style)),
          SizedBox(width: 110, child: Text('STATUS', style: style)),
          SizedBox(width: 130, child: Text('LAST LOGIN', style: style)),
          SizedBox(width: 110, child: Text('ACTIONS', style: style)),
        ],
      ),
    );
  }

  Widget _userRow(BuildContext context, AppUser user, {required bool isLast}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 150,
            child: Text(user.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
          ),
          SizedBox(
            width: 190,
            child: Text(
              user.email,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5, fontFamily: 'monospace'),
            ),
          ),
          SizedBox(
            width: 110,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: _badgeBg(user.role),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  user.role.shortLabel,
                  style: TextStyle(color: _badgeFg(user.role), fontSize: 11.5, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 110,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: user.active ? const Color(0xFF2E9E5B) : const Color(0xFFB0B7C0),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  user.active ? 'Active' : 'Inactive',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: user.active ? AppColors.text : AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 130,
            child: Text(user.lastLogin, style: const TextStyle(fontSize: 13)),
          ),
          SizedBox(
            width: 110,
            child: OutlinedButton(
              onPressed: () => appState.toggleUserActive(user.id),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                side: BorderSide(
                  color: user.active ? AppColors.border : const Color(0xFFBFDACE),
                ),
                foregroundColor: user.active ? AppColors.text : AppColors.accentDark,
              ),
              child: Text(
                user.active ? 'Deactivate' : 'Reactivate',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}