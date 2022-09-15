begin
  bills = Bill.joins(:bill_reserve)
  deleted_bills_with_active_subaccounts =
    bills
      .manual
      .where.not(deleted_at: nil)
      .where(bill_reserve: { archived_at: nil })

  smart_bills_with_active_subaccounts =
    bills.smart.not_deleted.where.not(bill_reserve: { archived_at: nil })

  active_flex_bills_with_inactive_subaccounts =
    bills.manual.not_deleted.where(bill_reserve: { archived_at: nil })

  deleted_bills_with_active_subaccounts.each do |bill|
    puts "Archiving deleted bill #{bill.id}'s related subaccount"
    Subaccounts::Archiver.new(
      subaccount: bill.bill_reserve,
      archiver: bill.deleter,
      skip_notifications: true
    ).process
  end

  smart_bills_with_active_subaccounts.each do |bill|
    puts "Archiving smart bill #{bill.id}'s related subaccount"
    Subaccounts::Archiver.new(
      subaccount: bill.bill_reserve,
      archiver: bill.creator,
      skip_notifications: true
    ).process
  end

  active_flex_bills_with_inactive_subaccounts.each do |bill|
    puts "Unarchiving flex bill #{bill.id}'s related subaccount"
    bill.bill_reserve.update(
      archiver: nil,
      archived_at: nil,
      soft_archived_at: nil
    )
  end
end
