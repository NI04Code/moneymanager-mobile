import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_badge.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/auto_capture/domain/entities/capture_models.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';

class CaptureRulesTab extends ConsumerWidget {
  const CaptureRulesTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final accRules =
        ref.watch(captureAccountRulesProvider).valueOrNull ?? const [];
    final catRules =
        ref.watch(captureCategoryRulesProvider).valueOrNull ?? const [];
    final accounts = ref
            .watch(accountsWithBalancesProvider)
            .valueOrNull
            ?.map((e) => e.account)
            .toList(growable: false) ??
        const <Account>[];
    final categories =
        ref.watch(allCategoriesProvider).valueOrNull ?? const <Category>[];

    final accountNames = {for (final a in accounts) a.id: a};
    final categoryNames = {for (final c in categories) c.id: c.name};

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.pageMargin,
        AppSpacing.md,
        AppSpacing.pageMargin,
        AppSpacing.xl + AppSpacing.screenBottomInset(context),
      ),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Source App / Text → Account',
                style: AppTypography.labelLg(color: colors.onSurfaceMuted),
              ),
            ),
            TextButton.icon(
              onPressed: accounts.isEmpty
                  ? null
                  : () => _showAddAccountRuleDialog(context, ref, accounts),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Add Alias'),
            ),
          ],
        ),
        if (accRules.isEmpty)
          LedgerCard(
            variant: LedgerCardVariant.sunken,
            child: Text(
              'No account aliases yet. Example: map "GoPay" or "com.gojek.app" to your GoPay wallet.',
              style: AppTypography.bodySm(color: colors.onSurfaceMuted),
            ),
          )
        else
          LedgerCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < accRules.length; i++) ...[
                  if (i > 0)
                    Divider(height: 1, thickness: 1, color: colors.outline),
                  ListTile(
                    title: Text(accRules[i].aliasPattern),
                    subtitle: Text(
                      '${accRules[i].matchTarget.label} → ${accountNames[accRules[i].accountId]?.name ?? 'Unknown Account'}',
                    ),
                    trailing: IconButton(
                      icon: Icon(Icons.delete_outline, color: colors.loss),
                      tooltip: 'Delete rule',
                      onPressed: () => ref
                          .read(autoCaptureRepositoryProvider)
                          ?.deleteAccountRule(accRules[i].id),
                    ),
                  ),
                ],
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.section),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Keyword / Merchant → Category',
                style: AppTypography.labelLg(color: colors.onSurfaceMuted),
              ),
            ),
            TextButton.icon(
              onPressed: categories.isEmpty
                  ? null
                  : () => _showAddCategoryRuleDialog(context, ref, categories),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Add Keyword'),
            ),
          ],
        ),
        if (catRules.isEmpty)
          LedgerCard(
            variant: LedgerCardVariant.sunken,
            child: Text(
              'No keyword rules yet. Example: map "grabfood" to your "Jajan" category.',
              style: AppTypography.bodySm(color: colors.onSurfaceMuted),
            ),
          )
        else
          LedgerCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < catRules.length; i++) ...[
                  if (i > 0)
                    Divider(height: 1, thickness: 1, color: colors.outline),
                  ListTile(
                    title: Text(catRules[i].keywordPattern),
                    subtitle: Row(
                      children: [
                        const Text('Category: '),
                        LedgerBadge(
                          label: categoryNames[catRules[i].categoryId] ??
                              'Unknown',
                          variant: LedgerBadgeVariant.neutral,
                        ),
                      ],
                    ),
                    trailing: IconButton(
                      icon: Icon(Icons.delete_outline, color: colors.loss),
                      tooltip: 'Delete rule',
                      onPressed: () => ref
                          .read(autoCaptureRepositoryProvider)
                          ?.deleteCategoryRule(catRules[i].id),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Future<void> _showAddAccountRuleDialog(
    BuildContext context,
    WidgetRef ref,
    List<Account> accounts,
  ) async {
    final aliasCtrl = TextEditingController();
    var target = CaptureMatchTarget.any;
    var selectedAccountId = accounts.first.id;
    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setLocal) => AlertDialog(
          title: const Text('New Account Alias'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: aliasCtrl,
                  decoration: const InputDecoration(
                    labelText: 'App Package or Text Alias',
                    hintText: 'e.g. gopay, bca mobile, com.gojek.app',
                  ),
                  autofocus: true,
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<CaptureMatchTarget>(
                  initialValue: target,
                  decoration: const InputDecoration(labelText: 'Match Against'),
                  items: CaptureMatchTarget.values
                      .map(
                        (t) => DropdownMenuItem(value: t, child: Text(t.label)),
                      )
                      .toList(growable: false),
                  onChanged: (v) {
                    if (v != null) setLocal(() => target = v);
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  initialValue: selectedAccountId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Target Account'),
                  items: accounts
                      .map(
                        (a) => DropdownMenuItem(
                          value: a.id,
                          child: Text('${a.name} (${a.currency})'),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: (v) {
                    if (v != null) setLocal(() => selectedAccountId = v);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final text = aliasCtrl.text.trim();
                if (text.isEmpty) return;
                await ref.read(autoCaptureRepositoryProvider)?.saveAccountRule(
                      aliasPattern: text,
                      matchTarget: target,
                      accountId: selectedAccountId,
                    );
                if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    aliasCtrl.dispose();
  }

  Future<void> _showAddCategoryRuleDialog(
    BuildContext context,
    WidgetRef ref,
    List<Category> categories,
  ) async {
    final kwCtrl = TextEditingController();
    final expenseCats = categories
        .where((c) => c.categoryType == CategoryType.expense)
        .toList(growable: false);
    final options = expenseCats.isNotEmpty ? expenseCats : categories;
    var selectedCategoryId = options.first.id;

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setLocal) => AlertDialog(
          title: const Text('New Category Keyword Rule'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: kwCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Merchant or Alert Keyword',
                    hintText: 'e.g. grabfood, gofood, kopi kenangan',
                  ),
                  autofocus: true,
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  initialValue: selectedCategoryId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: options
                      .map(
                        (c) => DropdownMenuItem(value: c.id, child: Text(c.name)),
                      )
                      .toList(growable: false),
                  onChanged: (v) {
                    if (v != null) setLocal(() => selectedCategoryId = v);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final kw = kwCtrl.text.trim();
                if (kw.isEmpty) return;
                await ref.read(autoCaptureRepositoryProvider)?.saveCategoryRule(
                      keywordPattern: kw,
                      categoryId: selectedCategoryId,
                    );
                if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    kwCtrl.dispose();
  }
}
