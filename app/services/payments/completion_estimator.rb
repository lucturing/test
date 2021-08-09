module Payments
  class CompletionEstimator
    ACH_STANDARD = 'ach_standard'
    ACH_SAMEDAY = 'ach_sameday'
    BILL_PAYMENT = 'bill_payment'
    WIRE = 'wire'

    def initialize(send_on:, payment_method:)
      @send_on = send_on.to_date
      @payment_method = payment_method
    end

    def to_hash
      { adjusted_send_on: adjusted_send_on, from: from, to: to }
    end

    def from
      BankingDaysFrom.new(from: send_on, days_to_add: minimum_days_to_process)
        .calculate
    end

    def to
      BankingDaysFrom.new(from: send_on, days_to_add: maximum_days_to_process)
        .calculate
    end

    def adjusted_send_on
      BankingDaysFrom.new(from: send_on, days_to_add: 0).calculate
    end

    private

    attr_reader :send_on, :payment_method

    def minimum_days_to_process
      case payment_method
      when ACH_STANDARD
        2
      when ACH_SAMEDAY
        0
      when BILL_PAYMENT
        6
      when WIRE
        0
      end
    end

    def maximum_days_to_process
      case payment_method
      when ACH_STANDARD
        3
      when ACH_SAMEDAY
        2
      when BILL_PAYMENT
        15
      when WIRE
        1
      end
    end
  end
end
