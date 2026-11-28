import 'package:flutter/material.dart';

import 'app_colors.dart';

bool matchesQuery(String query, List<String> fields) {
  final terms = query
      .toLowerCase()
      .trim()
      .split(RegExp(r'\s+'))
      .where((t) => t.isNotEmpty);
  if (terms.isEmpty) return true;

  final haystack = fields.join(' ').toLowerCase();
  return terms.every((t) => haystack.contains(t));
}

class AppSearchField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String hintText;
  final double? width;
  final double height;
  final Color? fillColor;
  final bool bordered;
  final double borderRadius;

  const AppSearchField({
    super.key,
    required this.controller,
    required this.onChanged,
    this.hintText = 'Search...',
    this.width = 280,
    this.height = 36,
    this.fillColor,
    this.bordered = true,
    this.borderRadius = 6,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);

    return SizedBox(
      width: width,
      height: height,
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, value, _) {
          return TextField(
            controller: controller,
            onChanged: onChanged,
            style: const TextStyle(fontSize: 12),
            textAlignVertical: TextAlignVertical.center,
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: const TextStyle(fontSize: 12, color: Colors.grey),
              prefixIcon: const Icon(
                Icons.search,
                size: 16,
                color: Colors.grey,
              ),
              prefixIconConstraints: const BoxConstraints(
                minWidth: 36,
                minHeight: 36,
              ),
              suffixIcon: value.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear',
                      padding: EdgeInsets.zero,
                      iconSize: 16,
                      splashRadius: 14,
                      icon: const Icon(Icons.close, color: Colors.grey),
                      onPressed: () {
                        controller.clear();
                        onChanged('');
                      },
                    ),
              suffixIconConstraints: const BoxConstraints(
                minWidth: 36,
                minHeight: 36,
              ),
              filled: true,
              fillColor: fillColor ?? AppColors.surface,
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
              enabledBorder: OutlineInputBorder(
                borderRadius: radius,
                borderSide: bordered
                    ? BorderSide(color: AppColors.border)
                    : BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: radius,
                borderSide: bordered
                    ? BorderSide(color: AppColors.accent)
                    : BorderSide.none,
              ),
            ),
          );
        },
      ),
    );
  }
}

class SearchEmptyState extends StatelessWidget {
  final String query;
  final String what;

  const SearchEmptyState({
    super.key,
    required this.query,
    this.what = 'results',
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off, size: 40, color: AppColors.borderStrong),
            const SizedBox(height: 12),
            Text(
              'No $what found for "$query"',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Try a different keyword.',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
