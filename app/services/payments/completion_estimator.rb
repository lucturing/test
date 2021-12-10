module Payments
  class CompletionEstimator
    class CalculationError < StandardError
    end
    ACH = 'ach'
    CHECK = 'check'
    CHECK_ISSUE = 'check_issue'
    WIRE = 'wire'

    def initialize(
      send_on:,
      payment_method:,
      service: 'standard',
      process_now: false
    )
      @send_on = send_on.to_date
      @payment_method = payment_method
      @service = service
      @process_now = process_now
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
      return send_on if process_now && payment_method == CHECK_ISSUE
      BankingDaysFrom.new(from: send_on, days_to_add: 0).calculate
    end

    private

    attr_reader :send_on, :payment_method, :service, :process_now

    def minimum_days_to_process
      case payment_method
      when ACH
        service == 'standard' ? 2 : 0
      when CHECK, CHECK_ISSUE
        6
      when WIRE
        0
      else
        raise(
          CalculationError,
          "Don't know how to estimate completion for #{payment_method} payments"
        )
      end
    end

    def maximum_days_to_process
      case payment_method
      when ACH
        service == 'standard' ? 3 : 2
      when CHECK, CHECK_ISSUE
        15
      when WIRE
        1
      else
        raise(
          CalculationError,
          "Don't know how to estimate completion for #{payment_method} payments"
        )
      end
    end
  end
end
