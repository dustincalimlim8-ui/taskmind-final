import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_search_field.dart';
import 'compose_message_dialog.dart';

class PeopleScreen extends StatefulWidget {
  const PeopleScreen({super.key});

  @override
  State<PeopleScreen> createState() => _PeopleScreenState();
}

class _PeopleScreenState extends State<PeopleScreen> {
  int _selectedFilterIndex = 0;

  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  final List<String> _filters = [
    'All Directory',
    'Instructors',
    'Students',
    'Teaching Assistants',
  ];

  static const Map<String, String> _filterRoles = {
    'Instructors': 'Instructor',
    'Students': 'Student',
    'Teaching Assistants': 'Teaching Assistant',
  };

  List<Map<String, dynamic>> get _filteredPeople {
    final selectedLabel = _filters[_selectedFilterIndex];
    final requiredRole =
        _filterRoles[selectedLabel]; // null for "All Directory"

    return _people.where((p) {
      final matchesTab = requiredRole == null || p['role'] == requiredRole;
      final matchesSearch = matchesQuery(_query, [
        p['name'] as String,
        p['role'] as String,
      ]);
      return matchesTab && matchesSearch;
    }).toList();
  }

  final List<Map<String, dynamic>> _people = const [
    {
      'name': 'Prof. Ryan Jay Fermo',
      'role': 'Instructor',
      'roleColor': Color(0xFFEEF2FF),
      'textColor': Color(0xFF4F46E5),
      'photo': 'assets/images/sir_ryan.jpg',
      'zoom': 1.8,
    },
    {
      'name': 'Prof. Jasmine De Guzman',
      'role': 'Instructor',
      'roleColor': Color(0xFFEEF2FF),
      'textColor': Color(0xFF4F46E5),
      'photo': 'https://i.pravatar.cc/200?img=47',
    },
    {
      'name': 'Prof. Maria Clariza Estoesta',
      'role': 'Instructor',
      'roleColor': Color(0xFFEEF2FF),
      'textColor': Color(0xFF4F46E5),
      'photo': 'https://i.pravatar.cc/200?img=45',
    },
    {
      'name': 'Sarah Jenkins',
      'role': 'Teaching Assistant',
      'roleColor': Color(0xFFDCFCE7),
      'textColor': Color(0xFF166534),
      'photo': 'https://i.pravatar.cc/200?img=32',
    },
    {
      'name': 'Dustin Agustine',
      'role': 'Student',
      'roleColor': Color(0xFFF1F5F9),
      'textColor': Color(0xFF475569),
      'photo': 'https://i.pravatar.cc/200?img=15',
    },
    {
      'name': 'Lance Edison Toledo',
      'role': 'Student',
      'roleColor': Color(0xFFF1F5F9),
      'textColor': Color(0xFF475569),
      'photo': 'assets/images/taskmind_logo.jpg',
    },
    {
      'name': 'Raven Garcia',
      'role': 'Student',
      'roleColor': Color(0xFFF1F5F9),
      'textColor': Color(0xFF475569),
      'photo': 'https://i.pravatar.cc/200?img=68',
    },
    {
      'name': 'Jessica Taylor',
      'role': 'Teaching Assistant',
      'roleColor': Color(0xFFDCFCE7),
      'textColor': Color(0xFF166534),
      'photo': 'https://i.pravatar.cc/200?img=25',
    },
    {
      'name': 'Ryan Corobong',
      'role': 'Student',
      'roleColor': Color(0xFFF1F5F9),
      'textColor': Color(0xFF475569),
      'photo': 'https://i.pravatar.cc/200?img=15',
    },
    {
      'name': 'John Denver Bernabe',
      'role': 'Student',
      'roleColor': Color(0xFFF1F5F9),
      'textColor': Color(0xFF475569),
      'photo': 'https://i.pravatar.cc/200?img=15',
    },
    {
      'name': 'Aries Pedrozo',
      'role': 'Student',
      'roleColor': Color(0xFFF1F5F9),
      'textColor': Color(0xFF475569),
      'photo': 'https://i.pravatar.cc/200?img=15',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Navigation & Search Bar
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
                      'People Directory',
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
                      hintText: 'Search people...',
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

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Wrap(
                  spacing: 8,
                  children: List.generate(_filters.length, (index) {
                    bool isSelected = _selectedFilterIndex == index;
                    return InkWell(
                      onTap: () => setState(() => _selectedFilterIndex = index),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.indigoBg
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _filters[index],
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.w500,
                            color: isSelected
                                ? AppColors.accent
                                : AppColors.textMuted,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
                Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppColors.blueBg,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Icon(
                          Icons.grid_view,
                          size: 16,
                          color: AppColors.accent,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Container(
                        padding: const EdgeInsets.all(4),
                        child: const Icon(
                          Icons.format_list_bulleted,
                          size: 16,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            if (_filteredPeople.isEmpty)
              SearchEmptyState(
                query: _query.isEmpty ? _filters[_selectedFilterIndex] : _query,
                what: _filters[_selectedFilterIndex] == 'All Directory'
                    ? 'people'
                    : _filters[_selectedFilterIndex].toLowerCase(),
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  int crossAxisCount = constraints.maxWidth > 900
                      ? 3
                      : (constraints.maxWidth > 600 ? 2 : 1);
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      mainAxisExtent: 200,
                    ),
                    itemCount: _filteredPeople.length,
                    itemBuilder: (context, index) {
                      final person = _filteredPeople[index];
                      return Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: AppColors.border),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              // Photo (falls back to initials)
                              _PersonAvatar(
                                name: person['name'],
                                photo: person['photo'],
                                zoom: (person['zoom'] as double?) ?? 1.0,
                                radius: 28,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                person['name'],
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: AppColors.text,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: person['roleColor'],
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  person['role'],
                                  style: TextStyle(
                                    color: person['textColor'],
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              SizedBox(
                                width: double.infinity,
                                height: 32,
                                child: OutlinedButton.icon(
                                  onPressed: () => showComposeMessageDialog(
                                    context,
                                    recipientName: person['name'] as String,
                                  ),
                                  icon: const Icon(
                                    Icons.email_outlined,
                                    size: 14,
                                  ),
                                  label: const Text(
                                    'Send Message',
                                    style: TextStyle(fontSize: 11),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.textSecondary,
                                    side: BorderSide(color: AppColors.border),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _PersonAvatar extends StatelessWidget {
  final String name;
  final String? photo;
  final double radius;

  final double zoom;

  const _PersonAvatar({
    required this.name,
    required this.photo,
    this.radius = 28,
    this.zoom = 1.0,
  });

  Widget _zoomed(Widget child) {
    if (zoom == 1.0) return child;
    return Transform.scale(
      scale: zoom,
      alignment: const Alignment(
        0,
        -0.15,
      ), // zoom toward the upper-middle (face)
      child: child,
    );
  }

  String get _initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty && !p.endsWith('.')) // skip "Prof."
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  Widget _fallback() {
    return Center(
      child: Text(
        _initials,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: radius * 0.6,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String? p = photo;
    Widget content;

    if (p == null || p.isEmpty) {
      content = _fallback();
    } else if (p.startsWith('http')) {
      content = Image.network(
        p,
        fit: BoxFit.cover,
        frameBuilder: (context, child, frame, wasSynchronouslyLoaded) =>
            _zoomed(child),
        errorBuilder: (context, error, stackTrace) {
          debugPrint('Photo failed to load: $p -> $error');
          return _fallback();
        },
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : _fallback(),
      );
    } else {
      content = Image.asset(
        p,
        fit: BoxFit.cover,
        frameBuilder: (context, child, frame, wasSynchronouslyLoaded) =>
            _zoomed(child),
        errorBuilder: (context, error, stackTrace) {
          debugPrint('Photo failed to load: $p -> $error');
          return _fallback();
        },
      );
    }

    return SizedBox(
      width: radius * 2,
      height: radius * 2,
      child: ClipOval(
        child: Container(color: const Color(0xFF1E293B), child: content),
      ),
    );
  }
}
