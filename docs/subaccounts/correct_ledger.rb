bal = 0
Goal
  .find(4441)
  .ledger_items
  .order(:created_at)
  .map do |li|
    if li.credit_amount_in_cents != 0
      bal += li.credit_amount_in_cents
    else
      bal -= li.debit_amount_in_cents
    end

    puts "#{li.id} is bad" if li.ending_balance_in_cents != bal
  end
