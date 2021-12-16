Account
  .find(1105)
  .subaccounts
  .map do |g|
    bal = 0
    g
      .ledger_items
      .order(:created_at)
      .map do |li|
        if li.credit_amount_in_cents != 0
          bal += li.credit_amount_in_cents
        else
          bal -= li.debit_amount_in_cents
        end

        if li.ending_balance_in_cents != bal
          li.update(ending_balance_in_cents: bal)
        end
      end
  end
