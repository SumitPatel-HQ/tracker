import 'account_management.dart';
import 'category_management.dart';
import 'common.dart';
import 'settings_routes.dart';

class Onboarding extends StatefulWidget {
  const Onboarding(this.s, {super.key});
  final Session s;
  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  String name = '', kind = 'bank', opening = '';
  int anchor = 1;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: FormPage(
        'Mindful Spend',
        [
          Align(
            alignment: Alignment.centerLeft,
            child: CircleAvatar(
              radius: 32,
              backgroundColor: softSage.withValues(alpha: .25),
              child: Icon(
                Icons.spa_rounded,
                color: context.colors.primary,
                size: 36,
              ),
            ),
          ),
          Text('Your money, on your device', style: context.type.headlineSmall),
          const Text(
            'No login or cloud sync. Keep an encrypted backup somewhere safe to recover your ledger.',
          ),
          const Text(
            'Preview build · Use fictional amounts only. Device recovery checks are pending.',
          ),
          const Text('Currency · $inrCurrencyLabel'),
          anchorPicker(anchor, (v) => setState(() => anchor = v)),
          Text('Your first account', style: context.type.titleLarge),
          choices(
            {'bank': 'Bank', 'cash': 'Cash'},
            kind,
            (v) => setState(() => kind = v),
          ),
          field('Account name', name, (v) => setState(() => name = v)),
          field(
            'Opening balance (optional)',
            opening,
            (v) => setState(() => opening = v),
            amount: true,
            signed: true,
          ),
          TextButton(
            onPressed: () => context.push(SettingsDestination.recoveryPath),
            child: const Text('Restore a backup'),
          ),
        ],
        'Start tracking',
        name.trim().isEmpty || optionalAmount(opening) == null
            ? null
            : () async {
                await widget.s.write(
                  (db) => db.setup(
                    name.trim(),
                    kind,
                    optionalAmount(opening)!,
                    anchor,
                  ),
                );
                if (context.mounted) context.go('/home');
              },
        dirty: false,
        close: false,
      ),
    ),
  );
}

Widget anchorPicker(
  int value,
  ValueChanged<int> change, {
  String label = 'Monthly cycle starts on day',
}) => pick(
  label,
  value,
  {for (int i = 1; i <= 31; i++) i: '$i'},
  change,
);

class Tools extends StatelessWidget {
  const Tools(this.s, {super.key});
  final Session s;
  @override
  Widget build(BuildContext context) {
    return PageBody('Local tools', [
      Panel([
        ListTile(
          leading: const Icon(Icons.settings_outlined),
          title: const Text('Settings'),
          onTap: () => context.push(SettingsDestination.landingPath),
        ),
        ListTile(
          leading: const Icon(Icons.shield_outlined),
          title: const Text('Backup and restore'),
          onTap: () => context.push(SettingsDestination.recoveryPath),
        ),
      ]),
      AccountManagement(s),
      CategoryManagement(s, showHeading: true),
      const ExpansionTile(
        title: Text('Quick tips'),
        children: [
          Text(
            'Use Transfer to move money between accounts. Split a purchase to track multiple categories. Tap a history item to edit it or delete it. Archived balances still count toward your total.',
          ),
        ],
      ),
      ListTile(
        leading: const Icon(Icons.description_outlined),
        title: const Text('Open-source licenses'),
        onTap: () => showLicensePage(
          context: context,
          applicationName: 'Mindful Spend',
        ),
      ),
    ]);
  }
}
