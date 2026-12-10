import 'package:flutter/material.dart';
import '../app_state.dart';

import '../theme/app_theme.dart';
import '../user_role.dart';

/// Shows the Add User dialog. Returns the new user's name via a
/// SnackBar-friendly result so the caller can confirm success.
Future<void> showAddUserDialog(BuildContext context, AppState appState) {
  final nameCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final passwordCtrl = TextEditingController();
  UserRole role = UserRole.designer;
  String? error;
  bool submitting = false;

  return showDialog(
    context: context,
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setState) {
          Future<void> submit() async {
            if (nameCtrl.text.trim().isEmpty ||
                emailCtrl.text.trim().isEmpty ||
                passwordCtrl.text.trim().isEmpty) {
              setState(() => error = 'Please fill in all required fields.');
              return;
            }

            setState(() {
              submitting = true;
              error = null;
            });

            // addUser is async now — it makes a real network call to
            // register the user on the backend — so this has to be
            // awaited. The dialog can't check the return value
            // synchronously anymore.
            final result = await appState.addUser(
              name: nameCtrl.text,
              email: emailCtrl.text,
              role: role,
              tempPassword: passwordCtrl.text,
            );

            if (!context.mounted) return; // dialog may have closed mid-request

            if (result != null) {
              setState(() {
                submitting = false;
                error = result;
              });
              return;
            }

            Navigator.of(context).pop();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('${nameCtrl.text.trim()} can now log in with the password you set.')),
            );
          }

          return Dialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text('Add User',
                                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 20),
                            onPressed: submitting ? null : () => Navigator.of(context).pop(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (error != null)
                        Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFDEEEC),
                            border: Border.all(color: const Color(0xFFF3C6C0)),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(error!, style: const TextStyle(color: AppColors.red, fontSize: 13)),
                        ),
                      _fieldLabel('Full name *'),
                      TextField(
                        controller: nameCtrl,
                        enabled: !submitting,
                        decoration: const InputDecoration(hintText: 'Full name'),
                      ),
                      const SizedBox(height: 14),
                      _fieldLabel('Email *'),
                      TextField(
                        controller: emailCtrl,
                        enabled: !submitting,
                        decoration: const InputDecoration(hintText: 'user@company.com'),
                      ),
                      const SizedBox(height: 14),
                      _fieldLabel('Role *'),
                      DropdownButtonFormField<UserRole>(
                        value: role,
                        items: UserRole.values
                            .map((r) => DropdownMenuItem(value: r, child: Text(r.label)))
                            .toList(),
                        onChanged: submitting ? null : (r) => setState(() => role = r ?? UserRole.designer),
                      ),
                      const SizedBox(height: 14),
                      _fieldLabel('Temp password *'),
                      TextField(
                        controller: passwordCtrl,
                        enabled: !submitting,
                        decoration: const InputDecoration(hintText: 'Temporary password'),
                      ),
                      const SizedBox(height: 22),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          OutlinedButton(
                            onPressed: submitting ? null : () => Navigator.of(context).pop(),
                            child: const Text('Cancel'),
                          ),
                          const SizedBox(width: 10),
                          ElevatedButton(
                            onPressed: submitting ? null : submit,
                            child: submitting
                                ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                                : const Text('Add User'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

Widget _fieldLabel(String text) => Padding(
  padding: const EdgeInsets.only(bottom: 6),
  child: Text(
    text,
    style: const TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.bold,
      letterSpacing: 0.4,
      color: AppColors.textMuted,
    ),
  ),
);