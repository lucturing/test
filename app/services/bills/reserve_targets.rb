module Bills
  class ReserveTargets
    attr_reader :account
    def initialize(account:)
      @account = account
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
            account.users.first.relationships.active&.last&.bill_info ||
              OpenStruct.new(data: [])
          )
          .data
          .map { |d| d['amountInCents'].to_i }
          .sum
    end

    def payments_in_reserve_window
      account
        .bill_payments
        .not_canceled
        .unpaid
        .where(due_date: 1.month.ago.to_date..account.bill_reserve_window_end)
        .where.not(bill_id: nil)
    end
  end
end
