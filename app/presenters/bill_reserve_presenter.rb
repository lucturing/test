class BillReservePresenter
  BILL_HISTORY_MINIMUM_APP_VERSION =
    ENV.fetch('BILL_HISTORY_MINIMUM_APP_VERSION', '4.3.2')
  attr_accessor :account, :app_version, :timezone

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

  def initialize(account:, app_version: nil, timezone: nil)
    @app_version = app_version
    @account = account
    @timezone = timezone || User::DEFAULT_TIMEZONE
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

  def schedule(include_paychecks: false)
    @schedule ||=
      if account.blank?
        []
      else
        bills
          .flat_map do |bill|
            bill.schedule.map do |date|
              if !app_version_supports_past_bill_payments? &&
                 date.to_date < Date.current
                next
              end

              {
                bill_id: bill.id,
                due_date: date,
                emoji: bill.emoji,
                status: status_for(bill, date)
              }
            end
          end
          .compact
          .sort_by { |s| s[:due_date] }
      end
  end

  def bills
    account
      .bills
      .not_deleted
      .includes(:bill_payments)
      .where.not(bill_payments: { status: BillPayment::CANCELED_STATUS })
  end

  def paycheck_streams
    account.paycheck_streams.not_archived.not_promoted.with_automatable_frequency
  end

  def automations
    account.automations.active.not_deleted
  end

  def smart_reserve
    Reserve.new(
      account&.balances&.smart_reserve_balance,
      account&.balances&.smart_reserve_target,
      smart_bills.select { |b| has_payment_in_window?(b) }
    )
  end

  def flex_reserve
    Reserve.new(
      account&.balances&.manual_reserve_balance,
      account&.balances&.manual_reserve_target,
      bills.manual.select { |b| has_payment_in_window?(b) }
    )
  end

  def bills
    @bills ||=
      if account
        account.bills.active.includes(:bill_payments).joins(:bill_payments)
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

  def has_payment_in_window?(bill)
    bill.bill_payments.next_in_window(timezone:).present?
  end

  def app_version_supports_past_bill_payments?
    @app_version_supports_past_bill_payments ||=
      Users::AppVersionGate.new(
        required_version: BILL_HISTORY_MINIMUM_APP_VERSION,
        user_version: app_version
      ).access_permitted?
  end
end
