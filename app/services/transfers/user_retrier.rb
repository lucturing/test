module Transfers
  class UserRetrier
    attr_reader :transfer, :user, :errors

    def initialize(transfer:, user:)
      @transfer = transfer
      @user = user
      @errors = []
    end

    def process
      validate_retry_ability
      return false if errors.present?

      revert_cancellation_state
      transfer
    end

    private

    def revert_cancellation_state
      transfer.update(processed_at: nil, status: :hold, process_on: process_on)
    end

    def validate_retry_ability
      if !transfer.retryable_by_user?(user)
        errors << 'Transfer is not retryable.'
      end
    end

    def process_on
      if (transfer.internal_book? || transfer.check? || transfer.external_book?)
        return Date.current
      end

      already_run_today =
        BatchTracker.exists?(
          schedule_date: Date.current,
          batch_type: BatchTracker.xfer_batch_type_for(transfer.service)
        )
      already_run_today ? Date.current + 1.day : Date.current
    end
  end
end
