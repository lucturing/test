stopprettier)

has_errors = []

Account.find(4476).subaccounts.map do |g|
  g = Goal.find(4476)
  bal = 0
  g.ledger_items.order(:created_at).map do |li|
    if li.credit_amount_in_cents != 0
      bal += li.credit_amount_in_cents
    else
      bal -= li.debit_amount_in_cents
    end


    if li.ending_balance_in_cents != bal
      has_errors << g.id
    end
  end
end; nil

has_errors
