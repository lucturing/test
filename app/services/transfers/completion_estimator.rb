require 'us_bank_holidays'

module Transfers
  class CompletionEstimator
    NEW_HOLD_DAYS = 5 # actually five but it shares the first day with the Processing last day
    NORMAL_HOLD_DAYS = 2
    AGE_THRESHOLD = 30
    PROCESSING_DAYS = 2 # three days but the third is quick into the hold time
    SAMEDAY_PROCESSING_DAYS = 1

    attr_accessor :transfer

    def estimate
      return nil unless transfer.process_on && account

      Payments::CompletionEstimator.new(
        immediate: immediate?,
        send_on: transfer.process_on,
        sent_on: transfer.effective_date,
        processing_days: processing_days,
        hold_days: account.transfer_hold_days
      ).estimate
    end

    def initialize(transfer:)
      @transfer = transfer
    end

    private

    def immediate?
      transfer.internal_book? || transfer.external_book?
    end

    def processing_days
      transfer.service == 'sameday' ? SAMEDAY_PROCESSING_DAYS : PROCESSING_DAYS
    end

    def account
      @account ||= transfer.involved_account
    end
  end
end
