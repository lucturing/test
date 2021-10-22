module Transfers
  class CompletionEstimator
    NEW_HOLD_DAYS = 5 # actually five but it shares the first day with the Processing last day
    NORMAL_HOLD_DAYS = 2
    AGE_THRESHOLD = 30
    PROCESSING_DAYS = 2 # three days but the third is quick into the hold time
    SAMEDAY_PROCESSING_DAYS = 1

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
        transfer.transaction_appeared_at
      end

      days_to_add =
        if account.miser?
          # On Miser, the transaction appears first, then the hold applies
          processing_days + hold_days
        else
          # TP/Piermont transfers hold the transaction from appearing until the hold is released
          processing_days + NORMAL_HOLD_DAYS
        end
      BankingDaysFrom.new(
        from: processed? ? transfer.effective_date : transfer.process_on,
        days_to_add: days_to_add,
        historical: processed?
      ).calculate
    end

    private

    def immediate?
      transfer.internal_book? || transfer.external_book? || transfer.wire? ||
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
      # check crossbank first, its always a push so no holds
      if from.is_a?(Account) && to.is_a?(Account) &&
           from.bank_client != to.bank_client
        return false
      else
        transfer.from_type == 'Counterparty'
      end
    end

    def processed?
      transfer.effective_date.present?
    end

    def account
      @account ||= transfer.account || transfer.involved_account
    end
  end
end
