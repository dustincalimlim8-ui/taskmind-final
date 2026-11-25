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

  // Notification States
  bool _emailAlerts = true;
  bool _pushReminders = false;
  bool _assignmentReminders = true;
  bool _gradeUpdates = true;

  // Appearance States
  bool _highDensityGrid = true;

  // Privacy States
  bool _visibleDirectory = true;
  bool _anonymousForum = false;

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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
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

      if (bytes == null ||
          bytes.isEmpty ||
          bytes.lengthInBytes > 800 * 1024) {
        _photoMessage('Please select an image up to 800 KB.');
        return;
      }

      final jpg = bytes.length >= 3 &&
          bytes[0] == 255 &&
          bytes[1] == 216 &&
          bytes[2] == 255;

      final png = bytes.length >= 8 &&
          bytes[0] == 137 &&
          bytes[1] == 80 &&
          bytes[2] == 78 &&
          bytes[3] == 71;

      final gif = bytes.length >= 6 &&
          bytes[0] == 71 &&
          bytes[1] == 73 &&
          bytes[2] == 70;

      if (!jpg && !png && !gif) {
        _photoMessage('Please select a valid JPG, PNG or GIF.');
        return;
      }

      try {
        final codec = await ui.instantiateImageCodec(
          bytes,
          targetWidth: 256,
        );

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

  void _saveProfile() {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Full name cannot be empty')),
      );
      return;
    }
    AuthService.updateProfile(
      name: _nameController.text,
      bio: _bioController.text,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile updated')),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Each section lists the words it can be found by.
    final sections = <_SettingsSection>[
      _SettingsSection(
        keywords: 'profile information avatar photo picture upload new remove '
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
                  Row(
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
                            style: const TextStyle(color: Colors.white, fontSize: 18),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      ElevatedButton(
                        onPressed: _photoBusy
                            ? null
                            : () => _changePhoto(remove: false),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.brandDeep,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        ),
                        child: const Text('Upload New', style: TextStyle(fontSize: 12)),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: _photoBusy
                            ? null
                            : () => _changePhoto(remove: true),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.redAccent,
                          side: BorderSide(color: AppColors.redBorder),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        ),
                        child: const Text('Remove', style: TextStyle(fontSize: 12)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text('JPG, GIF or PNG. Max size of 800K', style: TextStyle(fontSize: 11, color: Colors.grey)),
                  const SizedBox(height: 20),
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
                      onPressed: _saveProfile,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.brandDeep,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                      ),
                      child: const Text('Save Changes', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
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
        keywords: 'notification preferences email alerts push reminders '
            'assignment reminders grade updates daily summary course updates '
            'class cancellations global news browser instructor posts deadline '
            'submission scores annotations',
        children: [
          const _SectionHeader(title: 'Notification Preferences'),
          const SizedBox(height: 12),
          _SettingsGroup(
            children: [
              _SwitchTile(
                title: 'Email Alerts',
                subtitle: 'Receive daily summary logs of all course updates, class cancellations and global news.',
                value: _emailAlerts,
                onChanged: (val) => setState(() => _emailAlerts = val),
              ),
              _SwitchTile(
                title: 'Push Reminders',
                subtitle: 'Get real-time browser alerts immediately for immediate instructor posts.',
                value: _pushReminders,
                onChanged: (val) => setState(() => _pushReminders = val),
              ),
              _SwitchTile(
                title: 'Assignment Reminders',
                subtitle: 'Receive cautionary notifications 24 hours prior to deadline submission timings.',
                value: _assignmentReminders,
                onChanged: (val) => setState(() => _assignmentReminders = val),
              ),
              _SwitchTile(
                title: 'Grade Updates',
                subtitle: 'Get instantly updated when an instructor publishes scores and coursework annotations.',
                value: _gradeUpdates,
                onChanged: (val) => setState(() => _gradeUpdates = val),
                isLast: true,
              ),
            ],
          ),
          const SizedBox(height: 28),
        ],
      ),

      _SettingsSection(
        keywords: 'appearance performance settings dark theme mode high-density '
            'grid layout colors contrast spacing margins condensed lists screen',
        children: [
          const _SectionHeader(title: 'Appearance & Performance Settings'),
          const SizedBox(height: 12),
          _SettingsGroup(
            children: [
              ValueListenableBuilder<bool>(
                valueListenable: ThemeService.darkMode,
                builder: (context, isDark, _) => _SwitchTile(
                  title: 'Dark Theme Mode',
                  subtitle: 'Adapt the operational UI portal layout colors to safe-contrast dark values. '
                      'Turns the whole app black, including all screens, cards, dialogs and menus.',
                  value: isDark,
                  onChanged: (val) => ThemeService.setDark(val),
                ),
              ),
              _SwitchTile(
                title: 'High-Density Grid Layout',
                subtitle: 'Render smaller spacing, tighter margins and condensed lists to maximize screen real estate.',
                value: _highDensityGrid,
                onChanged: (val) => setState(() => _highDensityGrid = val),
                isLast: true,
              ),
            ],
          ),
          const SizedBox(height: 28),
        ],
      ),

      _SettingsSection(
        keywords: 'privacy portal visibility visible directory presence '
            'anonymous discussion forum posts class peers search profile '
            'email roster records hide picture boards',
        children: [
          const _SectionHeader(title: 'Privacy & Portal Visibility'),
          const SizedBox(height: 12),
          _SettingsGroup(
            children: [
              _SwitchTile(
                title: 'Visible Directory Presence',
                subtitle: 'Allow class peers to search your profile, email, and class roster records.',
                value: _visibleDirectory,
                onChanged: (val) => setState(() => _visibleDirectory = val),
              ),
              _SwitchTile(
                title: 'Anonymous Discussion Forum Posts',
                subtitle: 'Hide my profile metadata picture under posts on class discussion boards by default.',
                value: _anonymousForum,
                onChanged: (val) => setState(() => _anonymousForum = val),
                isLast: true,
              ),
            ],
          ),
          const SizedBox(height: 28),
        ],
      ),

      _SettingsSection(
        keywords: 'account connected services google workspace connection '
            'calendar drive sync uploads connected danger zone delete account '
            'permanently disable student access portfolio submission data',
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
                children: [
                  Row(
                    children: [
                      const Icon(Icons.g_mobiledata, size: 28, color: Colors.blue),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text('Google Workspace Connection', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            Text('Used to automatically sync Calendar and Drive uploads.', style: TextStyle(fontSize: 11, color: Colors.grey)),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.greenBg,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text('Connected', style: TextStyle(color: AppColors.greenText, fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 16.0),
                    child: Divider(height: 1, color: AppColors.border),
                  ),
                  const Text('Danger Zone', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.redAccent, fontSize: 13)),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Permanently disable the student access profile and remove all stored class portfolio submission data.',
                          style: TextStyle(fontSize: 11, color: Colors.grey),
                        ),
                      ),
                      OutlinedButton(
                        onPressed: () {},
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: const BorderSide(color: Colors.redAccent),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                        ),
                        child: const Text('Delete Account', style: TextStyle(fontSize: 12)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ];

    final bool anyMatch =
        sections.any((s) => matchesQuery(_query, [s.keywords]));

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Bar Navigation & Search
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: const [
                    Text('Portal', style: TextStyle(color: Colors.grey, fontSize: 13)),
                    Icon(Icons.chevron_right, size: 16, color: Colors.grey),
                    Text('Settings', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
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
                      child: Icon(Icons.stars, size: 18, color: AppColors.accent),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.blueBg,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text('2026', style: TextStyle(color: AppColors.accent, fontSize: 12, fontWeight: FontWeight.bold)),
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
      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.text),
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
                    Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                  ],
                ),
              ),
              Switch(
                value: value,
                onChanged: onChanged,
                activeColor: Colors.white,
                activeTrackColor: AppColors.brandDeep,
              ),
            ],
          ),
        ),
        if (!isLast) Divider(height: 1, indent: 20, endIndent: 20, color: AppColors.border),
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
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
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
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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