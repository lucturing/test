module Transfers
  class CompletionEstimator
    PROCESSING_DAYS = 3 # 3.2 business days; rounding down
    SAMEDAY_PROCESSING_DAYS = 3 # 2.2 business days; rounding up

    attr_accessor :transfer

    delegate :from, :to, to: :transfer

    def initialize(transfer:)
      @transfer = transfer
    end

    def estimate
      return nil unless transfer.process_on && account
      return transfer.process_on if immediate?

      if account.fbo? && transfer.transaction_appeared_at
        # on fbo, when the transaction is present, the hold has already completed
        return transfer.transaction_appeared_at
      end

      BankingDaysFrom.new(
        from: expected_process_date,
        days_to_add: processing_days,
        historical: processed?
      ).calculate
    end

    private

    def immediate?
      transfer.internal_book? || transfer.external_book? || transfer.wire? ||
        transfer.to_type == 'Counterparty'
    end

    def processed?
      transfer.effective_date.present?
    end

    def account
      @account ||= transfer.account || transfer.involved_account
    end

    def expected_process_date
      return transfer.effective_date if processed?

      if transfer.process_on == Date.current && daily_batch_processed?
        return transfer.process_on + 1.day
      end

      transfer.process_on
    end

    def processing_days
      transfer.service == 'sameday' ? SAMEDAY_PROCESSING_DAYS : PROCESSING_DAYS
    end

    def daily_batch_processed?
      BatchTracker.processed?(
        batch_type:
          if transfer.service == 'sameday'
            BatchTracker::SAMEDAY_TRANSFER_KEY
          else
            BatchTracker::STANDARD_TRANSFER_KEY
          end
      )
    end
  end
end
