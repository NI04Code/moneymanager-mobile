/// Registered application workspaces synchronized globally across tabs.
///
/// New workspaces (e.g. Savings Goals, Business) can be added here alongside
/// their drawer metadata without altering header widget structure.
enum AppWorkspace {
  dailyExpenses(
    label: 'Daily Expenses',
    subtitle: 'Cash flow, budgets & everyday spending',
  ),
  investments(
    label: 'Investments',
    subtitle: 'Brokerage cash, holdings & portfolio P/L',
  );

  const AppWorkspace({
    required this.label,
    required this.subtitle,
  });

  final String label;
  final String subtitle;
}
