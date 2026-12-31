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
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Material(
              elevation: 2,
              shadowColor: Colors.black38,
              color: c.surfaceContainer,
              borderRadius: BorderRadius.circular(32),
              clipBehavior: Clip.antiAlias,
              child: SizedBox(
                height: 64,
                child: Stack(
                  children: [
                    AnimatedAlign(
                      duration: context.motion,
                      curve: Curves.easeOut,
                      alignment: Alignment(-1 + 2 * index / 3, 0),
                      child: FractionallySizedBox(
                        widthFactor: .25,
                        child: Container(
                          height: 54,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                            color: c.primary.withValues(alpha: .15),
                            borderRadius: BorderRadius.circular(28),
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
                                child: InkWell(
                                  onTap: () => select(i),
                                  child: ExcludeSemantics(
                                    child: SizedBox(
                                      height: 64,
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            i == index ? tab.$3 : tab.$2,
                                            color: i == index
                                                ? c.primary
                                                : c.onSurfaceVariant,
                                          ),
                                          if (!context.narrow)
                                            FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                tab.$1,
                                                style: context.type.labelSmall,
                                              ),
                                            ),
                                        ],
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
          SizedBox.square(
            dimension: 64,
            child: Material(
              elevation: 2,
              shadowColor: Colors.black38,
              color: amber,
              borderRadius: BorderRadius.circular(20),
              child: IconButton(
                tooltip: 'Add transaction',
                onPressed: add,
                icon: const Icon(Icons.add_rounded, color: ink, size: 34),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
