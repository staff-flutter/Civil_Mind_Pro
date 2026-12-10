import 'dart:io';

import 'package:civil_mind_pro/user_role.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../app_state.dart';
import '../theme/app_theme.dart';

/// Needs the image_picker package:
///   image_picker: ^1.1.2
/// (any recent version works — it's just used to grab a File to hand
/// to AppState.updateProfileImage()).
class ProfilePage extends StatefulWidget {
  final AppState appState;
  const ProfilePage({super.key, required this.appState});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _refreshing = false;
  bool _uploading = false;
  String? _error;
  String? _successMessage;

  AppState get appState => widget.appState;

  Future<void> _refresh() async {
    setState(() {
      _refreshing = true;
      _error = null;
      _successMessage = null;
    });
    await appState.refreshCurrentUser(); // endpoint 6, /me
    if (!mounted) return;
    setState(() => _refreshing = false);
  }

  Future<void> _pickAndUpload() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked == null) return; // user cancelled

    setState(() {
      _uploading = true;
      _error = null;
      _successMessage = null;
    });

    final result = await appState.updateProfileImage(File(picked.path)); // endpoint 8

    if (!mounted) return;
    setState(() {
      _uploading = false;
      if (result != null) {
        _error = result;
      } else {
        _successMessage = 'Profile image updated.';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = appState.currentUser;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text('My Profile', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
                ),
                IconButton(
                  tooltip: 'Refresh from server',
                  onPressed: _refreshing ? null : _refresh,
                  icon: _refreshing
                      ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                      : const Icon(Icons.refresh, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 18),

            if (_error != null) _messageBox(_error!, isError: true),
            if (_successMessage != null) _messageBox(_successMessage!, isError: false),

            if (user == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: Text('Not logged in.', style: TextStyle(color: AppColors.textMuted))),
              )
            else
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  border: Border.all(color: AppColors.border),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle),
                          child: Text(
                            user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
                            style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(user.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                              const SizedBox(height: 2),
                              Text(user.email, style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    _infoRow('Role', user.role.label),
                    _infoRow('Organization ID', user.organizationId ?? '—'),
                    _infoRow('Last login', user.lastLogin),
                    const SizedBox(height: 18),
                    OutlinedButton.icon(
                      onPressed: _uploading ? null : _pickAndUpload,
                      icon: _uploading
                          ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                          : const Icon(Icons.photo_camera_outlined, size: 18),
                      label: Text(_uploading ? 'Uploading…' : 'Change profile photo'),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        SizedBox(
          width: 130,
          child: Text(label,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5, fontWeight: FontWeight.w600)),
        ),
        Expanded(child: Text(value, style: const TextStyle(fontSize: 13.5))),
      ],
    ),
  );

  Widget _messageBox(String message, {required bool isError}) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
    decoration: BoxDecoration(
      color: isError ? const Color(0xFFFDEEEC) : AppColors.accentTint,
      border: Border.all(color: isError ? const Color(0xFFF3C6C0) : const Color(0xFFBFDACE)),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      message,
      style: TextStyle(color: isError ? AppColors.red : AppColors.accentDark, fontSize: 13),
    ),
  );
}