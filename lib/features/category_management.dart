import 'common.dart';

class CategoryManagement extends StatelessWidget {
  const CategoryManagement(this.s, {super.key, this.showHeading = false});

  final Session s;
  final bool showHeading;

  @override
  Widget build(BuildContext context) {
    final categories = s.book!.categories;
    return Panel([
      if (showHeading) Text('Categories', style: context.type.titleLarge),
      TextButton.icon(
        onPressed: () => _edit(context, null),
        icon: const Icon(Icons.add),
        label: const Text('Add category'),
      ),
      for (final (i, c) in categories.indexed)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: badge(context, c.icon),
          title: Text(c.name),
          subtitle: Text(c.archived ? 'Archived' : c.kind),
          onTap: () => _edit(context, c),
          trailing: i == 0
              ? null
              : IconButton(
                  tooltip: 'Move ${c.name} up',
                  onPressed: () async {
                    final ids = categories.map((v) => v.id).toList();
                    ids.insert(i - 1, ids.removeAt(i));
                    try {
                      await s.write((db) => db.reorder(ids));
                    } catch (_) {
                      if (context.mounted) {
                        message(context, 'Could not reorder categories.');
                      }
                    }
                  },
                  icon: const Icon(Icons.arrow_upward),
                ),
        ),
    ]);
  }

  void _edit(BuildContext context, Category? cat) {
    String name = cat?.name ?? '',
        kind = cat?.kind ?? 'expense',
        icon = cat?.icon ?? 'category';
    bool archived = cat?.archived ?? false;
    sheet(
      context,
      StatefulBuilder(
        builder: (c, update) => FormPage(
          cat == null ? 'New category' : 'Edit category',
          [
            if (cat?.system != true)
              field('Category name', name, (v) => update(() => name = v))
            else
              Text(name),
            if (cat == null)
              choices(
                {'expense': 'Expense', 'income': 'Income'},
                kind,
                (v) => update(() => kind = v),
              ),
            Wrap(
              children: [
                for (final e in glyphs.entries)
                  IconButton(
                    tooltip: glyphLabel(e.key),
                    isSelected: glyphFor(e.key) == glyphFor(icon),
                    style: IconButton.styleFrom(
                      backgroundColor: glyphFor(e.key) == glyphFor(icon)
                          ? c.colors.surfaceContainer
                          : null,
                    ),
                    icon: Icon(e.value),
                    onPressed: () => update(() => icon = e.key),
                  ),
              ],
            ),
            if (cat != null && !cat.system)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Archive'),
                value: archived,
                onChanged: (v) => update(() => archived = v),
              ),
          ],
          'Save category',
          name.trim().isEmpty
              ? null
              : () async {
                  if (!archived &&
                      s.book!.categories.any(
                        (v) =>
                            v.id != cat?.id &&
                            !v.archived &&
                            v.name.toLowerCase() == name.trim().toLowerCase(),
                      )) {
                    throw const FormatException(
                      'This category name is already in use.',
                    );
                  }
                  await s.write(
                    (db) => db.category(
                      cat?.id,
                      name,
                      kind,
                      icon,
                      archived: archived,
                    ),
                  );
                },
        ),
      ),
    );
  }
}
