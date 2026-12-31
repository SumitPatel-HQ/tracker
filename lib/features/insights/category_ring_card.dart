import 'package:fl_chart/fl_chart.dart';
import '../../domain/insights_report.dart';
import '../common.dart';

/// Interactive category donut ring supporting both Expense and Income rings.
///
/// Touching/tapping a slice expands it and highlights the matching list row
/// (and vice versa). Every row shows a half-up integer percentage, and each
/// slice/row drills down to History filtered to that category & account scope.
class CategoryRingCard extends StatefulWidget {
  const CategoryRingCard({
    super.key,
    required this.session,
    required this.expenseRing,
    required this.incomeRing,
    required this.activeKind,
    required this.onKindChanged,
    required this.onTapCategory,
  });

  final Session session;
  final CategoryRingData expenseRing;
  final CategoryRingData incomeRing;
  final String activeKind;
  final ValueChanged<String> onKindChanged;
  final void Function(CategoryRingSlice slice, String kind) onTapCategory;

  @override
  State<CategoryRingCard> createState() => _CategoryRingCardState();
}

class _CategoryRingCardState extends State<CategoryRingCard> {
  int _selectedIndex = -1;

  @override
  void didUpdateWidget(covariant CategoryRingCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeKind != widget.activeKind) {
      _selectedIndex = -1;
    }
  }

  void _switchKind(String kind) {
    if (widget.activeKind == kind) return;
    setState(() => _selectedIndex = -1);
    widget.onKindChanged(kind);
  }

  void _handleSelect(int index, CategoryRingData ring) {
    if (index < 0 || index >= ring.slices.length) {
      setState(() => _selectedIndex = -1);
      return;
    }
    if (_selectedIndex == index) {
      widget.onTapCategory(ring.slices[index], ring.kind);
      return;
    }
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hidden = widget.session.hidden;
    final isExpense = widget.activeKind == 'purchase';
    final ring = isExpense ? widget.expenseRing : widget.incomeRing;
    final palette = isExpense
        ? [
            c.primary,
            c.secondary,
            const Color(0xff72949b),
            const Color(0xffba7658),
            const Color(0xff9684b0),
            softSage,
          ]
        : [
            c.secondary,
            c.primary,
            const Color(0xff72949b),
            const Color(0xff8fa891),
            const Color(0xff9684b0),
            const Color(0xffba7658),
          ];

    return Panel([
      Text('Categories', style: context.type.titleLarge),
      choices<String>(
        const {'purchase': 'Expense', 'income': 'Income'},
        widget.activeKind,
        _switchKind,
      ),
      if (hidden)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            'Show amounts to see category breakdowns.',
            style: context.type.bodyMedium?.copyWith(color: c.onSurfaceVariant),
          ),
        )
      else if (ring.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            isExpense
                ? 'No spending in this period.'
                : 'No income in this period.',
            style: context.type.bodyMedium?.copyWith(color: c.onSurfaceVariant),
          ),
        )
      else ...[
        Semantics(
          label:
              '${isExpense ? 'Expense' : 'Income'} categories by share, total ${widget.session.showMoney(ring.total)}. Select a category below to highlight or open History.',
          child: LayoutBuilder(
            builder: (context, box) {
              final size = box.maxWidth.clamp(0.0, 240.0);
              final selected =
                  _selectedIndex >= 0 && _selectedIndex < ring.slices.length
                  ? ring.slices[_selectedIndex]
                  : null;
              return Center(
                child: SizedBox.square(
                  dimension: size,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      PieChart(
                        PieChartData(
                          centerSpaceRadius: size * .34,
                          sectionsSpace: 2,
                          pieTouchData: PieTouchData(
                            touchCallback: (event, response) {
                              if (event is FlTapUpEvent) {
                                final idx =
                                    response
                                        ?.touchedSection
                                        ?.touchedSectionIndex ??
                                    -1;
                                _handleSelect(idx, ring);
                              }
                            },
                          ),
                          sections: [
                            for (final (i, slice) in ring.slices.indexed)
                              PieChartSectionData(
                                value: slice.value.toDouble(),
                                showTitle: false,
                                radius: i == _selectedIndex
                                    ? size * .12
                                    : size * .085,
                                color: palette[i % palette.length],
                              ),
                          ],
                        ),
                        duration: context.motion,
                      ),
                      IgnorePointer(
                        child: SizedBox(
                          width: size * .56,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  selected != null
                                      ? '${selected.label} · ${widget.session.showPercent(selected.value, ring.total)}'
                                      : isExpense
                                      ? 'Total spend'
                                      : 'Total income',
                                  style: context.type.labelSmall?.copyWith(
                                    color: c.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  widget.session.showMoney(
                                    selected?.value ?? ring.total,
                                  ),
                                  style: context.type.titleLarge?.copyWith(
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        for (final (i, slice) in ring.slices.indexed)
          _CategoryRow(
            color: palette[i % palette.length],
            slice: slice,
            subtitle:
                '${widget.session.showMoney(slice.value)} · ${widget.session.showPercent(slice.value, ring.total)}',
            selected: i == _selectedIndex,
            onTap: () => _handleSelect(i, ring),
            onOpenHistory: () => widget.onTapCategory(slice, ring.kind),
          ),
      ],
    ]);
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.color,
    required this.slice,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    required this.onOpenHistory,
  });

  final Color color;
  final CategoryRingSlice slice;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onOpenHistory;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: selected ? c.surfaceContainerLow : Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? c.primary : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              CircleAvatar(radius: 7, backgroundColor: color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      slice.label,
                      style: context.type.bodyMedium?.copyWith(
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: context.type.labelSmall?.copyWith(
                        color: c.onSurfaceVariant,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'View ${slice.label} in History',
                onPressed: onOpenHistory,
                icon: Icon(
                  Icons.chevron_right,
                  color: selected ? c.primary : c.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
