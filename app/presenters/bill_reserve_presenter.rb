class BillReservePresenter
  attr_accessor :account

  self::Result =
    Struct.new(
      :total_reserve_balance_in_cents,
      :total_reserve_target_in_cents,
      :schedule,
      :smart_reserve,
      :flex_reserve
    )

  self::Reserve =
    Struct.new(
      :reserve_balance_in_cents,
      :reserve_target_in_cents,
      :upcoming_bills
    )

  def initialize(account:)
    @account = account
  end

  def to_h
    present.to_h.tap do |result|
      result[:smart_reserve] = result[:smart_reserve].to_h
      result[:flex_reserve] = result[:flex_reserve].to_h
    end
  end

  def present
    Result.new(
      total_reserve_balance_in_cents,
      total_reserve_target_in_cents,
      schedule,
      smart_reserve,
      flex_reserve
    )
  end

  def status_for(bill, date)
    bill.bill_payments.find_by(due_date: date)&.status
  end

  def total_reserve_balance_in_cents
    account&.balances&.bill_reserve_balance
  end

  def total_reserve_target_in_cents
    account&.balances&.bill_reserve_target_balance
  end

  def schedule
    @schedule ||=
      account
        .bills
        .not_deleted
        .includes(:bill_payments)
        .where.not(bill_payments: { status: BillPayment::CANCELED_STATUS })
        .flat_map do |bill|
          bill.schedule.map do |date|
            {
              bill_id: bill.id,
              due_date: date,
              emoji: bill.emoji,
              status: status_for(bill, date)
            }
          end
        end
        .sort_by { |s| s[:due_date] }
  end

  def smart_reserve
    Reserve.new(
      account&.balances&.smart_reserve_balance,
      account&.balances&.smart_reserve_target,
      smart_bills
    )
  end

  def flex_reserve
    Reserve.new(
      account&.balances&.manual_reserve_balance,
      account&.balances&.manual_reserve_target,
      bills.manual
    )
  end

  def bills
    @bills ||=
      if account
        account
          .bills
          .includes(:next_bill_payment_in_window)
          .joins(:next_bill_payment_in_window)
          .not_deleted
      else
        Bill.none
      end
  end

  def smart_bills
    bills
      .smart
      .merge(smart_bill_payments_in_reserve_window)
      .order('bill_payments.due_date, bills.created_at')
      .distinct
  end

  def smart_bill_payments_in_reserve_window
    @smart_bill_payments_in_reserve_window ||=
      account&.bill_payments&.smart_reserve&.for_reserve_list.presence ||
        BillPayment.none
  end

  def status_for(bill, date)
    bill.bill_payments.not_canceled.find_by(due_date: date)&.status ||
      'not_yet_created'
  end
end
