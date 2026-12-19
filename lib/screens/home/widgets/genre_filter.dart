import 'package:flutter/material.dart';

/// Genre dropdown. [selected] must be one of [genres].
class GenreFilter extends StatelessWidget {
  const GenreFilter({
    super.key,
    required this.genres,
    required this.selected,
    required this.onChanged,
  });

  final List<String> genres;
  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      // Re-create the field when the value is changed from outside
      // (e.g. reset to 'All' because the genre disappeared).
      key: ValueKey(selected),
      initialValue: selected,
      dropdownColor: Colors.grey[900],
      style: const TextStyle(color: Colors.white),
      decoration: const InputDecoration(
        labelText: 'Filter by Genre',
        labelStyle: TextStyle(color: Colors.white),
      ),
      items: [
        for (final g in genres) DropdownMenuItem(value: g, child: Text(g)),
      ],
      onChanged: (value) {
        if (value != null) onChanged(value);
      },
    );
  }
}
