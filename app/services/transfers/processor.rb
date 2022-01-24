module Transfers
  class Processor
    attr_reader :transfer, :will_retry
    HOURS_BEFORE_TP_BATCH = 2

    delegate :from,
             :to,
             :amount_in_cents,
             :service,
             :require_balance_check,
             to: :transfer

    def initialize(transfer:)
      @transfer = transfer
      @will_retry = false
    end

    def self.next_standard_time
      (Treasury::Utils.next_standard_time - HOURS_BEFORE_TP_BATCH.hours)
        .in_time_zone('UTC')
    end

    def self.next_standard_time_from(d)
      base =
        Time.parse(
          "#{d.strftime('%Y-%m-%d')} #{Treasury::Utils::ACH_TIME_WINDOW}"
        )
      t = d >= base ? base + 1.day : base
      while !t.wday.in?(Treasury::Utils::ACH_ALLOWED_DAYS) ||
              Holidays.on(t, %i[us observed]).present?
        t += 1.day
      end
      (t - HOURS_BEFORE_TP_BATCH.hours).in_time_zone('UTC')
    end

    def validate_transfer
      unless from.class.to_s.in?(Transfer::PROCESSABLE_TYPES)
        transfer.cancel!(error_message: 'invalid from_type', by_user: false)
        notify_user_of_cancellation

        raise Transfers::ProcessingError.new(
                "'from' must be an #{Transfer::PROCESSABLE_TYPES.join(', ')}"
              )
      end

      if from.is_a?(Counterparty) && from.context != 'transfer'
        transfer.cancel!(error_message: 'invalid from context', by_user: false)
        notify_user_of_cancellation

        raise Transfers::ProcessingError.new(
                "'from' cannot be a paysomeone object"
              )
      end

      unless to.class.to_s.in?(Transfer::PROCESSABLE_TYPES)
        transfer.cancel!(error_message: 'invalid to_type', by_user: false)
        notify_user_of_cancellation
        raise Transfers::ProcessingError.new(
                "'to' must be an #{Transfer::PROCESSABLE_TYPES.join(', ')}"
              )
      end

      if from.is_a?(Counterparty) && require_balance_check
        from.update_balances(realtime_balances: true) if from.linked?

        if from.plaid_provided_balance
          unless from.last_available_balance >= amount_in_cents
            msg =
              "#{from.nickname} has insufficient funds to transfer in to Zeta"

            transfer.cancel!(error_message: msg, by_user: false)
            raise Transfers::ProcessingError.new(msg)
          end
        else
          ErrorLog.create(
            location: "#{self.class}#validate_transfer",
            message:
              'Transfer requires balance check but counterparty balance is not available',
            data: {
              transfer_id: transfer.id
            },
            source: transfer
          )
        end
      end
    end

    # only use during pre-processing cancelations. during processing in all the handlers
    # notifications are handled by the handler objects.
    def notify_user_of_cancellation
      if transfer.creator.is_a?(User) && !transfer.skip_notifications
        ActivityEvent.create(
          user: transfer.creator,
          event: Activity::Transfers::Canceled::EVENT,
          meta: {
            id: transfer.id
          }
        )
      end
    end

    def handler
      @handler ||=
        if transfer.internal_book?
          Transfers::Handlers::InternalBook
        elsif transfer.internal_ach?
          Transfers::Handlers::InternalAch
        elsif transfer.external_book?
          Transfers::Handlers::ExternalBook
        elsif transfer.check?
          Transfers::Handlers::Check
        elsif transfer.wire?
          Transfers::Handlers::Wire
        elsif from.is_a?(Counterparty) && to.is_a?(Account)
          Transfers::Handlers::AccountAndCounterparty
        elsif from.is_a?(Account) && to.is_a?(Counterparty)
          Transfers::Handlers::AccountAndCounterparty
        elsif from.is_a?(Counterparty) && to.is_a?(Subaccount)
          Transfers::Handlers::GoalAndCounterparty
        elsif from.is_a?(Subaccount) && to.is_a?(Counterparty)
          Transfers::Handlers::GoalAndCounterparty
        else
          nil
        end
    end

    def process(raise_errors: false, skip_pending_closure_check: false)
      if transfer.canceled_at? || transfer.status.in?(%w[canceled error sent])
        return false
      end

      if transfer.processed_at.present?
        if raise_errors
          raise Transfers::AlreadyProcessedError.new(
                  "#{transfer.id} has already been processed"
                )
        else
          return false
        end
      end

      if transfer.account.locked?
        transfer.cancel!(by_user: false, error_message: 'account is locked')
        notify_user_of_cancellation
        return false
      end

      cancel_because_closed =
        if skip_pending_closure_check
          false
        else
          transfer.account.closed? || transfer.account.submitted_for_closure?
        end
      if cancel_because_closed
        transfer.cancel!(by_user: false, error_message: 'account is closed')
        return false
      end

      validate_transfer
      transfer.update(status: 'submitting')
      begin
        unless handler
          raise Transfers::ProcessingError.new(
                  "#{transfer.id} does not have a handler"
                )
        end
        handler.new(transfer: transfer).process
      rescue FailedTransferError, ProcessingError => e
        ErrorLog.create(
          location: "#{handler&.name || self.class.name}#process",
          message: e.message,
          source: transfer,
          no_notify: true
        )
        raise e if raise_errors
      rescue InsufficientGoalFundsError => e
        raise e if raise_errors
      rescue AlreadyProcessedError => e
        raise e if raise_errors
      rescue WillRetryProcessingError
        @will_retry = ENV['SERVER_ENV'] == 'preprod' ? false : true
      ensure
        post_process
      end

      transfer
    end

    def post_process
      if will_retry
        transfer.update(status: 'hold')
        Transfers::SubmittalJob
          .set(wait_until: 2.minutes.from_now)
          .perform_later(transfer_id: transfer.id)
        return true
      end

      transfer.update(processed_at: Time.now.utc) unless transfer.processed_at

      if transfer.external_deposit? && transfer.status.in?(%w[pending sent]) &&
           transfer.tp_id.present? &&
           transfer.amount_in_cents > Tran::MICRODEPOSIT_THRESHOLD
        transfer.involved_account.mark_first_ach_deposit_processed
      end

      # enqueue bank books for immediate status updating - theyre close to real-time
      if transfer.external_book?
        Transfers::UpdaterJob.perform_later(transfer_id: transfer.id)
      end

      if transfer.recurring_transfer&.active?
        transfer.recurring_transfer.create_next_transfer
        Canary::Feeder.trigger(
          'recurring_transfers.next_instance_checker',
          { id: transfer.recurring_transfer_id, async: true }
        )
      end

      DigestAssigner.new(transfer: transfer).process

      if transfer.context == PaySomeone::Query::CONTEXT &&
           transfer.status.in?(%w[pending sent])
        ActivityEvent.create(
          event: Activity::PaySomeone::Sent::EVENT,
          user: transfer.creator,
          meta: {
            id: transfer.id,
            source_type: 'transfer'
          }
        )

        PaySomeone::NotifyRecipientsJob.perform_later(
          obj_type: 'Transfer',
          obj_id: transfer.id
        )
      end
    end
  end
end
