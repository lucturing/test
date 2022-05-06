module Transfers
  class CanceledRetrier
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
          retry_on_cancel: false
        )
      new_transfer.process_on =
        BankingDaysFrom.new(from: transfer.process_on, days_to_add: 1).calculate
      new_transfer.save

      if new_transfer.persisted?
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

      if transfer.provider == 'on-demand'
        @errors <<
          'Cannot retry an on-demand transfer. Handle the existing instead.'
      end
    end
  end
end
