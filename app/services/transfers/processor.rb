module Transfers
  class Processor
    attr_reader :transfer, :will_retry, :errors, :handler_obj
    HOURS_BEFORE_TP_BATCH = 2
    IS_PRODUCTION = ENV.fetch('SERVER_ENV', 'production') == 'production'

    delegate :from, :to, :amount_in_cents, :service, to: :transfer

    def initialize(transfer:)
      @transfer = transfer
      @will_retry = false
      @errors = []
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

    def validate_metadata
      unless from.class.to_s.in?(Transfer::PROCESSABLE_TYPES)
        transfer.cancel!(error_message: 'invalid from_type', by_user: false)
        notify_user_of_cancellation
        @errors << { 'from_type' => 'invalid' }
        raise Transfers::ProcessingError.new(
                "'from' must be an #{Transfer::PROCESSABLE_TYPES.join(', ')}"
              )
      end

      if from.is_a?(Counterparty) && from.paysomeone?
        transfer.cancel!(error_message: 'invalid from context', by_user: false)
        notify_user_of_cancellation
        @errors << { 'from_type' => 'invalid context' }
        raise Transfers::ProcessingError.new(
                "'from' cannot be a paysomeone object"
              )
      end

      unless to.class.to_s.in?(Transfer::PROCESSABLE_TYPES)
        transfer.cancel!(error_message: 'invalid to_type', by_user: false)
        notify_user_of_cancellation
        @errors << { 'to_type' => 'invalid' }
        raise Transfers::ProcessingError.new(
                "'to' must be an #{Transfer::PROCESSABLE_TYPES.join(', ')}"
              )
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
        elsif transfer.astra?
          if transfer.astra_transfer_type ==
               Transfer::ASTRA_CARD_TO_CARD_DEPOSIT_CODE
            Transfers::Handlers::AstraCardToCard
          else
            Transfers::Handlers::AstraAccountToCard
          end
        elsif [from.class, to.class].include?(Counterparty)
          Transfers::Handlers::Ach
        else
          nil
        end
    end

    def process(raise_errors: false, skip_pending_closure_check: false)
      if transfer.canceled_at? || transfer.status.in?(%w[canceled error sent])
        @errors << { 'id' => 'invalid status to process' }
        return false
      end

      if transfer.processed_at.present?
        @errors << { 'id' => 'has already been processed' }
        if raise_errors
          raise Transfers::AlreadyProcessedError.new(
                  "#{transfer.id} has already been processed"
                )
        else
          return false
        end
      end

      # PREPROD-ONLY ERROR
      unless IS_PRODUCTION
        if transfer.amount_in_cents == 420_69
          transfer.cancel!(by_user: false, error_message: 'Transfer amount is far too dank')
          @errors << { 'id' => 'Transfer amount is far too dank' }
          notify_user_of_cancellation
          return false
      end
      # /PREPROD-ONLY ERROR

      # ensure that every transfer (including instant books) have a process on
      transfer.update(process_on: Date.today) unless transfer.process_on

      if transfer.account.locked? && !transfer.bypass_account_locked
        transfer.cancel!(by_user: false, error_message: 'account is locked')
        @errors << { 'account' => 'is locked' }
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
        @errors << { 'account' => 'is closed' }
        transfer.cancel!(by_user: false, error_message: 'account is closed')
        return false
      end

      validate_metadata
      transfer.update(status: 'submitting')
      begin
        unless handler
          raise Transfers::ProcessingError.new(
                  "#{transfer.id} does not have a handler"
                )
        end
        @handler_obj = handler.new(transfer: transfer)
        handler_obj.process
      rescue FailedTransferError, ProcessingError => e
        @errors << { 'id' => e.message }
        unless transfer.cancelation_code.in?(
                 [Transfer::NSF_FAILED_CODE, Transfer::ACCOUNT_CLOSED_CODE]
               )
          ErrorLog.create(
            location: "#{handler&.name || self.class.name}#process",
            message: e.message,
            source: transfer,
            no_notify: true
          )
        end
        raise e if raise_errors
      rescue InsufficientGoalFundsError => e
        @errors << { 'id' => 'NSF' }
        raise e if raise_errors
      rescue AlreadyProcessedError => e
        @errors << { 'id' => 'Already processed' }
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

      transfer.update(processed_at: Time.current) unless transfer.processed_at

      if transfer.external_deposit? && transfer.status.in?(%w[pending sent]) &&
           transfer.tp_id.present? &&
           transfer.amount_in_cents > Tran::MICRODEPOSIT_THRESHOLD
        transfer.involved_account.mark_first_ach_deposit_processed(
          transfer: transfer
        )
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

      if transfer.creator.is_a?(User)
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

      if transfer.source.is_a?(BillPayment)
        transfer.source.error! if transfer.status == Transfer::ERRORED_STATUS
      end

      if transfer.status == Transfer::ERRORED_STATUS
        # If we've already marked the nearest automation instance
        # as errored, don't do anything.
        unless transfer.spawned_automation_instances.first&.errored?
          # Find the nearest automation instance for this transfer's recurring
          # transfer that has not been processed and mark it as errored.
          transfer
            .spawned_automation_instances
            .pending
            .unprocessed
            .each do |automation_instance|
              automation_instance&.mark_errored(
                error_message:
                  (
                    transfer.returned_error_object&.message ||
                      Transfers::TransfersErrors::CANCELED_MESSAGE
                  ).sub('transfer', 'automation')
              )
            end
        end
      end
    end
  end
end
