module Transfers
  class CompletionEstimator
    NEW_HOLD_DAYS = 5 # actually five but it shares the first day with the Processing last day
    NORMAL_HOLD_DAYS = 2
    AGE_THRESHOLD = 30
    PROCESSING_DAYS = 2 # three days but the third is quick into the hold time
    SAMEDAY_PROCESSING_DAYS = 1

    attr_accessor :transfer

    def initialize(transfer:)
      @transfer = transfer
    end

    def estimate
      return nil unless transfer.process_on && account
      return transfer.process_on if immediate?

      BankingDaysFrom.new(
        from: processed? ? transfer.effective_date : transfer.process_on,
        days_to_add: processing_days + hold_days,
        historical: processed?
      ).calculate
    end

    private

    def immediate?
      transfer.internal_book? || transfer.external_book? ||
        transfer.to_type == 'Counterparty'
    end

    def processing_days
      return 0 if processed?

      transfer.service == 'sameday' ? SAMEDAY_PROCESSING_DAYS : PROCESSING_DAYS
    end

    def hold_days
      credit? ? account.transfer_hold_days : 0
    end

    def credit?
      transfer.amount_in_cents > 0
    end

    def processed?
      transfer.effective_date.present?
    end

    def account
      @account ||= transfer.involved_account
    end
  end
end
