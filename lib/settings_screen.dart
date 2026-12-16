import 'dart:async';

import 'package:flutter/foundation.dart';

import 'drive_bridge.dart';

import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_search_field.dart';
import 'auth_service.dart';
import 'theme_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _bioController;

  bool _profileBusy = false;

  @override
  void initState() {
    super.initState();
    final user = AuthService.currentUser;
    _nameController = TextEditingController(text: user?.name ?? '');
    _emailController = TextEditingController(text: user?.email ?? '');
    _bioController = TextEditingController(text: user?.bio ?? '');
  }

  @override
  void dispose() {
    _searchController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  bool _photoBusy = false;

  void _photoMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _changePhoto({required bool remove}) async {
    if (_photoBusy) return;

    final uid = AuthService.currentUser?.uid;
    if (uid == null) return;

    setState(() => _photoBusy = true);

    try {
      if (remove) {
        await AuthService.updateProfilePhoto(null);
        _photoMessage('Profile picture removed.');
        return;
      }

      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'gif'],
        withData: true,
      );

      if (result == null || !mounted) return;

      final file = result.files.single;
      final bytes = file.bytes;

      if (bytes == null || bytes.isEmpty || bytes.lengthInBytes > 800 * 1024) {
        _photoMessage('Please select an image up to 800 KB.');
        return;
      }

      final jpg =
          bytes.length >= 3 &&
          bytes[0] == 255 &&
          bytes[1] == 216 &&
          bytes[2] == 255;

      final png =
          bytes.length >= 8 &&
          bytes[0] == 137 &&
          bytes[1] == 80 &&
          bytes[2] == 78 &&
          bytes[3] == 71;

      final gif =
          bytes.length >= 6 &&
          bytes[0] == 71 &&
          bytes[1] == 73 &&
          bytes[2] == 70;

      if (!jpg && !png && !gif) {
        _photoMessage('Please select a valid JPG, PNG or GIF.');
        return;
      }

      try {
        final codec = await ui.instantiateImageCodec(bytes, targetWidth: 256);

        try {
          final frame = await codec.getNextFrame();
          frame.image.dispose();
        } finally {
          codec.dispose();
        }
      } catch (_) {
        _photoMessage('Invalid or damaged image.');
        return;
      }

      if (!mounted || AuthService.currentUser?.uid != uid) return;

      await AuthService.updateProfilePhoto(bytes);
      _photoMessage('Profile picture updated.');
    } catch (e) {
      debugPrint('Profile photo error: $e');
      _photoMessage('Unable to save profile picture.');
    } finally {
      if (mounted) {
        setState(() => _photoBusy = false);
      }
    }
  }

  Future<void> _saveProfile() async {
    if (_profileBusy) return;

    final name = _nameController.text.trim();

    if (name.isEmpty || name.length > 150) {
      _photoMessage('Full name must contain 1 to 150 characters.');
      return;
    }

    setState(() => _profileBusy = true);

    try {
      await AuthService.updateProfile(
        name: name,
        bio: _bioController.text.trim(),
      );

      if (!mounted) return;
      _photoMessage('Profile updated successfully.');
    } catch (e) {
      debugPrint('Profile save failed: $e');
      _photoMessage('Unable to save profile. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _profileBusy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final mobile = MediaQuery.sizeOf(context).width < 600;
    // Each section lists the words it can be found by.
    final sections = <_SettingsSection>[
      _SettingsSection(
        keywords:
            'profile information avatar photo picture upload new remove '
            'full name email address bio about yourself',
        children: [
          const _SectionHeader(title: 'Profile Information'),
          const SizedBox(height: 12),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: BorderSide(color: AppColors.border),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ValueListenableBuilder(
                        valueListenable: AuthService.currentUserNotifier,
                        builder: (context, user, _) => CircleAvatar(
                          radius: 30,
                          backgroundColor: const Color(0xFF1E293B),
                          foregroundImage: user?.photoBytes == null
                              ? null
                              : MemoryImage(user!.photoBytes!),
                          child: Text(
                            user?.initials ?? '?',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                            ),
                          ),
                        ),
                      ),
                      ElevatedButton(
                        onPressed: _photoBusy
                            ? null
                            : () => _changePhoto(remove: false),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.brandDeep,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                        ),
                        child: const Text(
                          'Upload New',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                      OutlinedButton(
                        onPressed: _photoBusy
                            ? null
                            : () => _changePhoto(remove: true),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.redAccent,
                          side: BorderSide(color: AppColors.redBorder),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                        ),
                        child: const Text(
                          'Remove',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'JPG, GIF or PNG. Max size of 800K',
                    style: TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                  const SizedBox(height: 20),
                  if (mobile) ...[
                    _InputField(
                      label: 'Full Name',
                      hintText: 'John Doe',
                      controller: _nameController,
                    ),
                    const SizedBox(height: 16),
                    _InputField(
                      label: 'Email Address',
                      hintText: 'johndoe@gmail.com',
                      controller: _emailController,
                      enabled: false,
                    ),
                  ] else
                    Row(
                      children: [
                        Expanded(
                          child: _InputField(
                            label: 'Full Name',
                            hintText: 'John Doe',
                            controller: _nameController,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _InputField(
                            label: 'Email Address',
                            hintText: 'johndoe@gmail.com',
                            controller: _emailController,
                            enabled: false, // email is the account's login ID
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 16),
                  _InputField(
                    label: 'Bio',
                    hintText: 'Tell us a bit about yourself...',
                    controller: _bioController,
                    maxLines: 3,
                  ),
                  const SizedBox(height: 20),
                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton(
                      onPressed: _profileBusy ? null : _saveProfile,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.brandDeep,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      child: Text(
                        _profileBusy ? 'Saving...' : 'Save Changes',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 28),
        ],
      ),

      _SettingsSection(
        keywords: 'notifications assignment reminders grades deadline updates',
        children: [
          const _SectionHeader(title: 'Notifications'),
          const SizedBox(height: 12),
          _SettingsGroup(
            children: [
              _InfoTile(
                icon: Icons.notifications_active_outlined,
                title: 'In-app notifications',
                subtitle: 'View classroom updates and available notifications using the notification bell.',
              ),
              if (!(AuthService.currentUser?.isInstructor ?? false))
                const _InfoTile(
                  icon: Icons.assignment_outlined,
                  title: 'Assignment reminders',
                  subtitle: 'Automatically displays assignments due today, tomorrow, and recently missed deadlines.',
                ),
            ],
          ),
          const SizedBox(height: 28),
        ],
      ),

      _SettingsSection(
        keywords: 'appearance dark theme mode colors contrast',
        children: [
          const _SectionHeader(title: 'Appearance'),
          const SizedBox(height: 12),
          _SettingsGroup(
            children: [
              ValueListenableBuilder<bool>(
                valueListenable: ThemeService.darkMode,
                builder: (context, isDark, _) => _SwitchTile(
                  title: 'Dark Theme Mode',
                  subtitle:
                      'Switch between light and dark appearance. '
                      'Applies to the current app session.',
                  value: isDark,
                  onChanged: (val) => ThemeService.setDark(val),
                  isLast: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
        ],
      ),

      _SettingsSection(
        keywords: 'privacy security profile directory classroom file sharing',
        children: [
          const _SectionHeader(title: 'Privacy & Security'),
          const SizedBox(height: 12),
          _SettingsGroup(
            children: const [
              _InfoTile(
                icon: Icons.shield_outlined,
                title: 'Private account information',
                subtitle: 'Your private Firestore profile is restricted to your account. Signed-in users can retrieve your directory name using your user ID.',
              ),
              _InfoTile(
                icon: Icons.lock_outline,
                title: 'Classroom permissions',
                subtitle: 'Classroom records are restricted according to membership and account permissions.',
              ),
              _InfoTile(
                icon: Icons.link_outlined,
                title: 'Google Drive file sharing',
                subtitle: 'Files shared using Anyone with the link may be opened by anyone who obtains that link. Disconnecting Drive does not revoke existing file sharing.',
              ),
            ],
          ),
          const SizedBox(height: 28),
        ],
      ),

      _SettingsSection(
        keywords: 'account connected services google drive connect disconnect',
        children: [
          const _SectionHeader(title: 'Account & Connected Services'),
          const SizedBox(height: 12),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: BorderSide(color: AppColors.border),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [const _DriveConnectionCard()],
              ),
            ),
          ),
        ],
      ),
    ];

    final bool anyMatch = sections.any(
      (s) => matchesQuery(_query, [s.keywords]),
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: mobile ? 16 : 32,
          vertical: mobile ? 16 : 24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Bar Navigation & Search
            if (mobile)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Portal > Settings',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 12),
                  AppSearchField(
                    controller: _searchController,
                    hintText: 'Search settings...',
                    width: double.infinity,
                    height: 44,
                    onChanged: (value) => setState(() => _query = value),
                  ),
                ],
              )
            else
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: const [
                      Text(
                        'Portal',
                        style: TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                      Icon(Icons.chevron_right, size: 16, color: Colors.grey),
                      Text(
                        'Settings',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      AppSearchField(
                        controller: _searchController,
                        hintText: 'Search settings...',
                        onChanged: (value) => setState(() => _query = value),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Icon(
                          Icons.stars,
                          size: 18,
                          color: AppColors.accent,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.blueBg,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '2026',
                          style: TextStyle(
                            color: AppColors.accent,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            const SizedBox(height: 24),

            if (!anyMatch)
              SizedBox(
                width: double.infinity,
                child: SearchEmptyState(query: _query, what: 'settings'),
              ),

            for (final section in sections)
              Visibility(
                visible: matchesQuery(_query, [section.keywords]),
                maintainState: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: section.children,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SettingsSection {
  final String keywords;
  final List<Widget> children;

  const _SettingsSection({required this.keywords, required this.children});
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.bold,
        color: AppColors.text,
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  final List<Widget> children;
  const _SettingsGroup({required this.children});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: AppColors.border),
      ),
      child: Column(children: children),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _InfoTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.brandDeep, size: 24),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool isLast;

  const _SwitchTile({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 14.0),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              Switch(
                value: value,
                onChanged: onChanged,
                activeThumbColor: Colors.white,
                activeTrackColor: AppColors.brandDeep,
              ),
            ],
          ),
        ),
        if (!isLast)
          Divider(
            height: 1,
            indent: 20,
            endIndent: 20,
            color: AppColors.border,
          ),
      ],
    );
  }
}

class _InputField extends StatelessWidget {
  final String label;
  final String hintText;
  final int maxLines;
  final TextEditingController? controller;
  final bool enabled;

  const _InputField({
    required this.label,
    required this.hintText,
    this.maxLines = 1,
    this.controller,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          maxLines: maxLines,
          enabled: enabled,
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: const TextStyle(fontSize: 12, color: Colors.grey),
            filled: true,
            fillColor: enabled ? AppColors.surface : AppColors.subtle,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: BorderSide(color: AppColors.border),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: const BorderSide(color: Colors.indigo),
            ),
          ),
        ),
      ],
    );
  }
}

class _DriveConnectionCard extends StatefulWidget {
  const _DriveConnectionCard();

  @override
  State<_DriveConnectionCard> createState() => _DriveConnectionCardState();
}

class _DriveConnectionCardState extends State<_DriveConnectionCard> {
  bool _connected = false;
  bool _busy = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _connected = DriveBridge.isConnected;

    _timer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!mounted) return;

      final next = DriveBridge.isConnected;

      if (_connected != next) {
        setState(() => _connected = next);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _toggleConnection() async {
    if (_busy || !(kIsWeb || defaultTargetPlatform == TargetPlatform.android)) {
      return;
    }

    final uid = AuthService.currentUser?.uid;
    if (uid == null) return;

    setState(() => _busy = true);

    try {
      if (DriveBridge.isConnected) {
        await DriveBridge.disconnect();
      } else {
        if (!await DriveBridge.connect()) {
          throw StateError('Google Drive authorization was not completed.');
        }
      }

      if (!mounted || AuthService.currentUser?.uid != uid) {
        return;
      }

      setState(() {
        _connected = DriveBridge.isConnected;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _connected
                ? 'Google Drive connected successfully.'
                : 'Google Drive disconnected.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to complete Google Drive connection.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: AppColors.greenBg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                Icons.cloud_outlined,
                color: AppColors.greenText,
                size: 26,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Google Drive',
                    style: TextStyle(
                      color: AppColors.text,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Personal cloud storage',
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: _connected ? AppColors.greenBg : AppColors.subtle,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _connected ? 'Connected' : 'Not connected',
                style: TextStyle(
                  color: _connected
                      ? AppColors.greenText
                      : colors.onSurfaceVariant,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          'Connect your personal Google Drive to attach and '
          'upload coursework files. TaskMind only accesses '
          'files authorized by you.',
          style: TextStyle(
            color: colors.onSurfaceVariant,
            fontSize: 12,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 14),
        if (!(kIsWeb || defaultTargetPlatform == TargetPlatform.android))
          const Text(
            'Google Drive connection is currently available '
            'on the TaskMind website.',
            style: TextStyle(fontSize: 12),
          )
        else
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _busy ? null : _toggleConnection,
              icon: _busy
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(_connected ? Icons.link_off : Icons.link, size: 18),
              label: Text(
                _busy
                    ? 'Please wait...'
                    : _connected
                    ? 'Disconnect Google Drive'
                    : 'Connect Google Drive',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: _connected
                    ? colors.error
                    : AppColors.brandDeep,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
