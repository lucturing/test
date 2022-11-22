module Bills
  class ReserveTargets
    attr_reader :account, :timezone
    def initialize(account:, timezone: User::DEFAULT_TIMEZONE)
      @account = account
      @timezone = timezone
    end

    def total_bill_reserve_target
      @total_bill_reserve_target ||=
        manual_reserve_target + smart_reserve_target
    end

    def smart_reserve_target
      @smart_reserve_target ||=
        payments_in_reserve_window
          .smart_reserve
          .pluck(:amount_in_cents)
          .sum
          .abs + bill_info_balance
    end

    def manual_reserve_target
      @manual_reserve_target ||=
        payments_in_reserve_window
          .manual_reserve
          .pluck(:amount_in_cents)
          .sum
          .abs
    end

    private

    def bill_info_balance
      @bill_info_balance ||=
        (
            account.users.first.relationships.active&.first&.bill_info ||
              OpenStruct.new(data: [])
          )
          .data
          .map { |d| d['amountInCents'].to_i }
          .sum
    end

    def payments_in_reserve_window
      account
        .bill_payments
        .for_reserve_target(timezone: timezone)
        .joins(:bill)
        .merge(Bill.active)
    end
  end
end
