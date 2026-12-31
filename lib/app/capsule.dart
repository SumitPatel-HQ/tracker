import 'package:flutter/material.dart';
import '../theme/sage.dart';

class Capsule extends StatelessWidget {
  const Capsule({
    super.key,
    required this.index,
    required this.select,
    required this.add,
  });
  final int index;
  final ValueChanged<int> select;
  final VoidCallback add;
  static const tabs = [
    ('Home', Icons.home_outlined, Icons.home_rounded),
    (
      'Budget',
      Icons.account_balance_wallet_outlined,
      Icons.account_balance_wallet,
    ),
    ('Insights', Icons.insights_outlined, Icons.insights),
    ('History', Icons.receipt_long_outlined, Icons.receipt_long),
  ];
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = c.brightness == Brightness.dark;
    final pillColor = dark ? c.surfaceContainerHigh : c.surfaceContainer;
    final indicatorColor = Color.alphaBlend(
      c.primary.withValues(alpha: dark ? 0.26 : 0.30),
      pillColor,
    );
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 6),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Material(
              elevation: 6,
              shadowColor: Colors.black38,
              color: pillColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
                side: dark
                    ? BorderSide(
                        color: c.outlineVariant.withValues(alpha: 0.28),
                      )
                    : BorderSide.none,
              ),
              clipBehavior: Clip.antiAlias,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: SizedBox(
                  height: 56,
                  child: Stack(
                    children: [
                      AnimatedAlign(
                        duration: context.motion,
                        curve: Curves.easeOut,
                        alignment: AlignmentDirectional(-1 + 2 * index / 3, 0),
                        child: FractionallySizedBox(
                          widthFactor: .25,
                          child: Container(
                            height: 48,
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              color: indicatorColor,
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          for (final (i, tab) in tabs.indexed)
                            Expanded(
                              child: Semantics(
                                button: true,
                                selected: i == index,
                                label: tab.$1,
                                child: Tooltip(
                                  message: tab.$1,
                                  excludeFromSemantics: true,
                                  child: Padding(
                                    padding: const EdgeInsets.all(4),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(24),
                                      splashColor: c.primary.withValues(
                                        alpha: 0.12,
                                      ),
                                      highlightColor: c.primary.withValues(
                                        alpha: 0.08,
                                      ),
                                      hoverColor: c.primary.withValues(
                                        alpha: 0.06,
                                      ),
                                      onTap: () => select(i),
                                      child: ExcludeSemantics(
                                        child: SizedBox(
                                          height: 48,
                                          child: Center(
                                            child: Icon(
                                              i == index ? tab.$3 : tab.$2,
                                              size: 24,
                                              color: i == index
                                                  ? c.onSurface
                                                  : c.onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SizedBox.square(
            dimension: 56,
            child: Material(
              elevation: 3,
              shadowColor: Colors.black38,
              color: amber,
              borderRadius: BorderRadius.circular(16),
              child: IconButton(
                tooltip: 'Add transaction',
                onPressed: add,
                icon: const Icon(Icons.add_rounded, color: ink, size: 28),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
