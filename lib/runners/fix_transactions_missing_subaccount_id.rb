DRY_RUN = true
HEADERS = %w[
  tran_id
  amount_in_cents
  ledger_item_id
  bill_payment_id
  original_envelope_amount_in_cents
  subaccount_id
  current_subaccount_bal
  new_envelope_amount_in_cents
]

# Not returned by query below
# other_tx_ids = [5563509, 5563502, 5557517, 5546854, 5542421, 3355206, 3355204, 3347486, 3347453]

def affected_transactions
  Tran
    .not_archived.joins(:ledger_items).where(
      subaccount_id: nil
    ).group(:id).having(<<~SQL)
      COUNT(
        ledger_items.id
      ) FILTER (
        WHERE 'SubaccountAdjuster#apply_debit'=ledger_items.originated_from
        ) >= 1 AND COUNT(
        ledger_items.id
      ) FILTER (
        WHERE 'SubaccountAdjuster#revert.debit'=ledger_items.originated_from
        ) = 0#{'  '}
    SQL
end

report = CSV.generate(headers: true) do |csv|
  csv << HEADERS
  affected_transactions.find_each do |tx|
    li = tx
         .ledger_items
         .find_by(originated_from: 'SubaccountAdjuster#apply_debit')

    new_subaccount = if tx.bill_payment_id
                       tx.bill_payment.bill_reserve
                     else
                       li.subaccount
                     end
    original_amount = tx.tran_events.where.not(
      external_type: 'hold_release'
    ).order(:created_at).first.amount_in_cents
    was_full_applied = original_amount == li.debit_amount_in_cents
    new_amt_in_cents = if was_full_applied
                         tx.amount_in_cents
                       else
                         li.debit_amount_in_cents
                       end
    csv << [
      tx.id,
      tx.amount_in_cents,
      li&.id,
      tx.bill_payment_id,
      tx.envelope_amount_in_cents,
      new_subaccount.id,
      new_subaccount.balance_in_cents,
      new_amt_in_cents
    ]
    next if DRY_RUN

    tx.update(
      envelope_amount_in_cents: new_amt_in_cents,
      subaccount_id: new_subaccount.id
    )
  end
end

puts report
