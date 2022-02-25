Subaccount
  .where(balance_in_cents: 0)
  .left_joins(:ledger_items)
  .having('COUNT(ledger_items.id) > 0')
  .group('subaccounts.id')
  .find_each(&:update_balance)
