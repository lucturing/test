module Transfers
  class CanceledRetrier
    AUTO_RETRY_LIMIT = 2 # 3 total instances: orig, child1, child2. if child2 fails, thats it

    RETRY_CODES = [
      Transfer::PLAID_AUTO_VERIF_FAILED_CODE,
      Transfer::PLAID_VERIFIED_BUT_CANCELED_CODE,
      Transfer::NSF_FAILED_CODE
    ]

    attr_reader :transfer, :new_transfer, :errors

    def initialize(transfer:)
      @transfer = transfer
      @errors = []
    end

    def process
      validate_retry_ability
      return false if errors.present?
      unless should_retry?
        @errors << 'This transfer exhausted its retry limit.'
        return false
      end

      @new_transfer =
        Transfer.new(
          amount_in_cents: transfer.amount_in_cents,
          bypass_account_locked: transfer.bypass_account_locked,
          bypass_ach_limit: transfer.bypass_ach_limit,
          context: transfer.context,
          creator: transfer.creator,
          from: transfer.from,
          to: transfer.to,
          limit_type: transfer.limit_type,
          memo: transfer.memo,
          notes: transfer.notes,
          provider: transfer.provider,
          require_balance_check: transfer.require_balance_check,
          service: transfer.service,
          source: transfer.source,
          recurring_transfer: transfer.recurring_transfer,
          root_adjustment: transfer.root_adjustment,
          original_transfer: transfer,
          retry_on_cancel: true
        )
      new_transfer.process_on =
        BankingDaysFrom.new(from: transfer.process_on, days_to_add: 1).calculate
      new_transfer.save

      if new_transfer.persisted?
        new_transfer.source&.update(status: BillPayment::PROCESSED_STATUS)
        new_transfer
      else
        ErrorLog.create(
          location: 'Transfer::CanceledRetrier#process',
          message: 'Could not generate a retry for a canceled Transfer',
          source: new_transfer,
          data: {
            errors: errors,
            new_transfer_errors: new_transfer.errors.full_messages
          }
        )
        nil
      end
    end

    def should_retry?
      # get all the transfers up the retry hierarchy
      # then check the count of those transfers against the limit
      chain = [transfer.original_transfer]
      to_walk = chain.last
      check_limit = AUTO_RETRY_LIMIT + 1
      while to_walk && check_limit <= check_limit
        chain << to_walk&.original_transfer
        to_walk = chain.last
        check_limit += 1
      end

      chain.compact.count <= AUTO_RETRY_LIMIT
    end

    def validate_retry_ability
      unless transfer.retry_on_cancel
        @errors << 'Transfer must be flagged for retry to be retried.'
      end

      unless transfer.cancelation_code.in?(RETRY_CODES)
        @errors <<
          'Transfer doesnt have a cancelation reason that can be retried'
      end

      if transfer.context == 'paysomeone'
        @errors << 'Cannot retry a transfer trying to paysomeone'
      end

      @errors << 'Cannot retry a wire transfer' if transfer.provider == 'wire'

      if transfer.service == 'on-demand'
        @errors <<
          'Cannot retry an on-demand transfer. Handle the existing instead.'
      end
    end
  end
end
