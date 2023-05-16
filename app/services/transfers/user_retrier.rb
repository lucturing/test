module Transfers
  class UserRetrier
    attr_reader :transfer, :user, :errors

    ERRORS = {
      not_retryable: 'Transfer is not retryable.',
      nsf: 'Could not retry due to insufficient funds.',
      locked: 'Account is currently locked.',
      generic: 'There was a problem processing this transfer.'
    }

    def initialize(transfer:, user:)
      @transfer = transfer
      @user = user
      @errors = []
    end

    def process
      validate_retry_ability

      return false if errors.present?

      revert_cancellation_state
      reprocess_transfer
      if errors.present?
        return false
      else
        if transfer.source_type == 'BillPayment'
          transfer.source&.update(status: BillPayment::PROCESSED_STATUS)
        end
        transfer
      end
    end

    private

    def reprocess_transfer
      processor.process

      if transfer.status.in?(Transfer::FAILED_STATUSES)
        if transfer.error_message.match?(/insufficient funds/i)
          errors << ERRORS[:nsf]
        else
          errors << ERRORS[:generic]
        end
      end
    rescue Transfers::ProcessingError => e
      errors << ERRORS[:generic]
    end

    def revert_cancellation_state
      transfer.update(
        canceled_at: nil,
        cancelation_code: nil,
        canceled_by_user: nil,
        error_message: nil,
        processed_at: nil,
        status: :hold,
        process_on: process_on
      )
      transfer.update_completion_estimate
    end

    def validate_retry_ability
      errors << ERRORS[:not_retryable] if !transfer.retryable_by_user?(user)
      return if errors.present?

      # Don't even bother invoking the processor if some basics aren't covered
      errors << ERRORS[:locked] if transfer.account.locked?
      return if errors.present?

      if transfer.to_type == Counterparty.name &&
           transfer.account.available_balance < transfer.amount_in_cents
        errors << ERRORS[:nsf]
      end
    end

    def process_on
      if (transfer.internal_book? || transfer.check? || transfer.external_book?)
        return Date.current
      end

      already_run_today =
        ::BatchTracker.exists?(
          schedule_date: Date.current,
          batch_type: ::BatchTracker.xfer_batch_type_for(transfer.service)
        )
      already_run_today ? Date.current + 1.day : Date.current
    end

    def processor
      @processor ||= ::Transfers::Processor.new(transfer: transfer)
    end
  end
end
