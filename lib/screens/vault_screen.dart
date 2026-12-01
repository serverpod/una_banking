import 'package:flutter/widgets.dart';
import 'package:una/una.dart';
import 'package:una_banking/money.dart';
import 'package:una_banking/session.dart';
import 'package:una_banking/widgets/flows.dart';
import 'package:una_banking/widgets/pieces.dart';

/// A vault: its photo, how far along it is, the money in and out, and
/// round-ups.
class VaultScreen extends StatelessWidget {
  const VaultScreen({required this.vaultId, super.key});

  final String vaultId;

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final scheme = theme.colorScheme;
    final session = context.bank;
    final vault = session.vault(vaultId);
    final history = session.transactions
        .where((txn) => txn.vaultId == vault.id)
        .toList();
    final left = vault.target - vault.saved;
    // At the pace of the round-ups and a weekly €25, when it is full.
    final weeks = (left / (vault.roundUps ? 37 : 25)).ceil();
    return UnaScaffold(
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          UnaSliverAppBar.large(
            title: Text(vault.name),
            subtitle: Text(
              '${money(vault.saved, Currency.eur, decimals: 0)} of ${money(vault.target, Currency.eur, decimals: 0)}',
            ),
            expandedHeight: 240,
            // In line with the page under it on a wide window.
            maxWidth: 760,
            // The bar shows its background as it is: the ground the
            // titles are read on, in either brightness, is the app's.
            background: Stack(
              fit: StackFit.expand,
              children: [
                UnaRevealImage.asset(vault.photo, fit: BoxFit.cover),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        theme.colorScheme.background.withValues(alpha: 0),
                        theme.colorScheme.background,
                      ],
                      stops: const [.45, 1],
                    ),
                  ),
                ),
              ],
            ),
          ),
          SliverToBoxAdapter(
            child: UnaPageContainer(
              maxWidth: 760,
              child: UnaColumn(
                gap: GapSize.lg,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  UnaCard(
                    child: Row(
                      children: [
                        UnaProgressRing(
                          value: vault.progress,
                          size: 88,
                          strokeWidth: 9,
                          semanticLabel: '${vault.name} progress',
                          child: Text(
                            '${(vault.progress * 100).round()}%',
                            style: theme.textTheme.large
                                .copyWith(
                                  fontWeight: FontWeight.w700,
                                )
                                .tabular,
                          ),
                        ),
                        const Gap.lg(),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              BalanceText(
                                vault.saved,
                                Currency.eur,
                                size: 30,
                              ),
                              const Gap.xs(),
                              Text(
                                vault.reached
                                    ? 'Goal reached. Time to book it!'
                                    : '${money(left, Currency.eur, decimals: 0)} to go · about $weeks ${weeks == 1 ? 'week' : 'weeks'} at this pace',
                                style: theme.textTheme.muted,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  UnaRow(
                    gap: GapSize.sm,
                    children: [
                      Expanded(
                        child: UnaButton(
                          leading: const PhosphorIcon(
                            PhosphorIconsBold.plus,
                          ),
                          onPressed: () => showVaultMoneyFlow(context, vault),
                          child: const Text('Add money'),
                        ),
                      ),
                      Expanded(
                        child: UnaButton.outline(
                          leading: const PhosphorIcon(
                            PhosphorIconsBold.minus,
                          ),
                          onPressed: vault.saved > 0
                              ? () => showVaultMoneyFlow(
                                  context,
                                  vault,
                                  withdraw: true,
                                )
                              : null,
                          child: const Text('Take out'),
                        ),
                      ),
                    ],
                  ),
                  UnaListSection(
                    margin: EdgeInsets.zero,
                    header: const Text('Saving automatically'),
                    children: [
                      UnaSwitchListTile(
                        secondary: UnaIconTile(
                          icon: const PhosphorIcon(
                            PhosphorIconsRegular.coins,
                          ),
                          foregroundColor: scheme.tint,
                        ),
                        title: const Text('Round-ups'),
                        subtitle: const Text(
                          'Every card payment rounded up to the next euro, the change saved here',
                        ),
                        value: vault.roundUps,
                        onChanged: (value) =>
                            session.update(() => vault.roundUps = value),
                      ),
                      UnaListTile(
                        leading: const UnaIconTile(
                          icon: PhosphorIcon(
                            PhosphorIconsRegular.calendarCheck,
                          ),
                        ),
                        title: const Text('Weekly transfer'),
                        subtitle: const Text('€25 every Monday from EUR'),
                        showChevron: true,
                        onTap: () => showDemoToast(
                          context,
                          'Weekly transfer',
                          description: 'Change it under Payments › Scheduled.',
                        ),
                      ),
                    ],
                  ),
                  UnaListSection(
                    margin: EdgeInsets.zero,
                    header: const Text('History'),
                    children: [
                      if (history.isEmpty)
                        const UnaListTile(
                          title: Text('Nothing moved yet'),
                          subtitle: Text('Money you add shows here'),
                        ),
                      for (final txn in history)
                        UnaListTile(
                          leading: UnaIconTile(
                            icon: PhosphorIcon(
                              txn.amount < 0
                                  ? PhosphorIconsRegular.arrowDown
                                  : PhosphorIconsRegular.arrowUp,
                            ),
                          ),
                          title: Text(
                            txn.amount < 0 ? 'Added' : 'Taken out',
                          ),
                          subtitle: Text(dayHeading(txn.date)),
                          trailing: AmountText(
                            -txn.amount,
                            Currency.eur,
                            sign: true,
                            style: theme.textTheme.small.copyWith(
                              fontWeight: FontWeight.w600,
                              color: scheme.foreground,
                            ),
                          ),
                        ),
                      UnaListTile(
                        leading: const UnaIconTile(
                          icon: PhosphorIcon(PhosphorIconsRegular.coins),
                        ),
                        title: const Text('Round-ups since you opened it'),
                        trailing: AmountText(
                          vault.saved * .08,
                          Currency.eur,
                          style: theme.textTheme.small.copyWith(
                            fontWeight: FontWeight.w600,
                            color: scheme.foreground,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
