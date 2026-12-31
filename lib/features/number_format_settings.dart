import 'common.dart';
import 'settings.dart' show saveSetting;

class NumberFormatSettings extends StatelessWidget {
  const NumberFormatSettings(this.s, {super.key});
  final Session s;

  static const int _samplePositive = 12345678;
  static const int _sampleZero = 0;
  static const int _sampleNegative = -12345678;
  static const int _sampleLarge = 98765432109;
  static const int _samplePercentPart = 2;
  static const int _samplePercentTotal = 3;

  @override
  Widget build(BuildContext context) {
    final policy = s.numberFormat;
    final grouping = policy.grouping;
    final decimals = policy.percentDecimals;
    final numericStyle = context.type.bodyLarge?.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final labelStyle = context.type.labelMedium?.copyWith(
      color: context.colors.onSurfaceVariant,
    );

    final narrow = context.narrow;

    Widget previewRow(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: narrow
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(label, style: labelStyle),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(value, maxLines: 1, style: numericStyle),
                ),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              spacing: 12,
              children: [
                Expanded(child: Text(label, style: labelStyle)),
                Flexible(
                  child: Text(
                    value,
                    textAlign: TextAlign.end,
                    style: numericStyle,
                  ),
                ),
              ],
            ),
    );

    String amount(int paise) =>
        s.hidden ? '••••' : money(paise, grouping: grouping);

    return PageBody('Number format', [
      Panel([
        Text('INR digit grouping', style: context.type.titleLarge),
        choices<NumberGrouping>(
          {
            NumberGrouping.indian: NumberGrouping.indian.label,
            NumberGrouping.international: NumberGrouping.international.label,
          },
          grouping,
          (v) => saveSetting(
            context,
            () => s.preference(numberGroupingKey, v.value),
          ),
        ),
        previewRow(
          'Indian example',
          money(_samplePositive, grouping: NumberGrouping.indian),
        ),
        previewRow(
          'International example',
          money(_samplePositive, grouping: NumberGrouping.international),
        ),
      ]),
      Panel([
        Text('Percentage precision', style: context.type.titleLarge),
        choices<int>(
          const {0: '0 places', 1: '1 place', 2: '2 places'},
          decimals,
          (v) => saveSetting(
            context,
            () => s.preference(percentPrecisionKey, '$v'),
          ),
        ),
        previewRow(
          'Representative share (2 of 3)',
          s.hidden
              ? '••••'
              : formatPercentRatio(
                  _samplePercentPart,
                  _samplePercentTotal,
                  decimals: decimals,
                ),
        ),
      ]),
      Panel([
        Text('Preview', style: context.type.titleLarge),
        if (s.hidden)
          Text(
            'Amounts are currently hidden.',
            style: context.type.bodyMedium?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
        previewRow('Amount', amount(_samplePositive)),
        previewRow('Zero', amount(_sampleZero)),
        previewRow('Negative', amount(_sampleNegative)),
        previewRow('Large', amount(_sampleLarge)),
        previewRow(
          'Percentage',
          s.hidden
              ? '••••'
              : formatPercentRatio(
                  _samplePercentPart,
                  _samplePercentTotal,
                  decimals: decimals,
                ),
        ),
        const SizedBox(height: 4),
        Text(
          'Display only. Fixed two-decimal money, input parsing, balances, '
          'split validation, and budget status bands stay unchanged.',
          style: context.type.bodySmall?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
      ]),
    ]);
  }
}
