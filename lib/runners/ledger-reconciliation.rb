begin
  ids = [
    { 56_626 => 2_826_436 },
    { 56_629 => 2_833_661 },
    { 56_633 => 2_831_625 },
    { 60_602 => 2_833_623 },
    { 60_603 => 2_836_538 },
    { 60_604 => 2_831_350 },
    { 60_606 => 2_835_878 },
    { 60_625 => 2_829_814 },
    { 60_792 => 2_834_192 },
    { 60_999 => 2_831_822 },
    { 61_039 => 2_836_730 },
    { 61_065 => 2_826_391 }
  ]
  ids.each do |info|
    bp_id = info.keys.first
    tx_id = info.values.first
    bp = BillPayment.find(bp_id)
    bill = bp.bill
    tx = Tran.find(tx_id)

    next unless bill.manual_reserve? && bill.bill_reserve.active?

    adjuster =
      Transactions::SubaccountAdjuster.new(
        tx: tx,
        subaccount: bill.bill_reserve
      )

    # Attempt to apply this TX to subaccount
    applied = adjuster.apply(allow_credit: true)

    if !applied
      # If this failed, un-tag TX from bill payment
      tx.update!(bill_payment_id: nil)
      bp.update!(transaction_appeared_at: nil)
    end
  end
end
