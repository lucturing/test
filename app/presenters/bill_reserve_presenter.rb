class BillReservePresenter
  attr_accessor :user, :account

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
      :upcoming_bill_payments
    )

  def initialize(user:, account:)
    @user = user
    @account = account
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

  private

  def total_reserve_balance_in_cents
    account.balances.bill_reserve_balance
  end

  def total_reserve_target_in_cents
    account.balances.bill_reserve_target_balance
  end

  def schedule
    @schedule ||=
      bills.flat_map do |bill|
        bill.schedule.map { |date| { due_date: date, emoji: bill.emoji } }
      end
  end

  def smart_reserve
    Reserve.new(
      account.balances.smart_reserve_balance,
      account.balances.smart_reserve_target,
      account.bill_payments.smart_reserve.for_reserve_list
    )
  end

  def flex_reserve
    Reserve.new(
      account.balances.manual_reserve_balance,
      account.balances.manual_reserve_target,
      account.bill_payments.manual_reserve.for_reserve_list
    )
  end

  def bills
    @bills ||= ::Bill.where(account: account).not_deleted
  end
end
