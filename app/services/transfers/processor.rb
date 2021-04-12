module Transfers
  class Processor
    attr_reader :transfer
    HOURS_BEFORE_TP_BATCH = 2

    delegate :from, :to, :amount_in_cents, :service, to: :transfer

    def initialize(transfer:)
      @transfer = transfer
    end

    def self.next_zeta_time
      d =
        Time.parse(
          "#{Time.now.utc.strftime('%Y-%m-%d')} #{Treasury::Ach::TIME_WINDOW}"
        ) - HOURS_BEFORE_TP_BATCH.hours
      d <= Time.now.utc ? d + 1.day : d
    end

    def self.next_standard_time
      (Treasury::Ach.next_standard_time - HOURS_BEFORE_TP_BATCH.hours)
        .in_time_zone('UTC')
    end

    def self.next_standard_time_from(d)
      base =
        Time.parse("#{d.strftime('%Y-%m-%d')} #{Treasury::Ach::TIME_WINDOW}")
      t = d >= base ? base + 1.day : base
      while !t.wday.in?(Treasury::Ach::ALLOWED_DAYS) ||
              Holidays.on(t, %i[us observed]).present?
        t += 1.day
      end
      (t - HOURS_BEFORE_TP_BATCH.hours).in_time_zone('UTC')
    end

    def validate_transfer
      unless from.class.to_s.in?(%w[Goal Counterparty Account])
        transfer.update(
          error_message: 'invalid from_type',
          canceled_at: Time.now.utc,
          canceled_by_user: false
        )
        notify_user_of_cancellation

        raise Transfers::ProcessingError.new(
                "'from' must be an Account, Counterparty or a Goal"
              )
      end

      unless to.class.to_s.in?(%w[Goal Counterparty Account])
        transfer.update(
          error_message: 'invalid to_type',
          canceled_at: Time.now.utc,
          canceled_by_user: false
        )
        notify_user_of_cancellation
        raise Transfers::ProcessingError.new(
                "'to' must be an Account, Counterparty or a Goal"
              )
      end

      if transfer.involved_account.tp_locked
        transfer.cancel!(by_user: false)
        transfer.update(error_message: 'account is locked')
        notify_user_of_cancellation
        raise Transfers::ProcessingError.new(
                'account locked, transfer will not be proccessed '
              )
      end

      if transfer.involved_account.closed?
        transfer.cancel!(by_user: false)
        transfer.update(error_message: 'account is closed')
        raise Transfers::ProcessingError.new(
                'account closed, transfer will not be proccessed '
              )
      end
    end

    def notify_user_of_cancellation
      ActivityEvent.create(
        user: transfer.creator,
        event: Activity::Transfers::Errored::EVENT,
        meta: { id: transfer.id }
      )
      if transfer.creator.partner
        ActivityEvent.create(
          user: transfer.creator.partner,
          event: Activity::Transfers::Errored::EVENT,
          meta: { id: transfer.id }
        )
      end
    end

    def handler
      @handler ||=
        if transfer.book?
          Transfers::Handlers::Book
        elsif from.is_a?(Counterparty) && to.is_a?(Account)
          Transfers::Handlers::AccountAndCounterparty
        elsif from.is_a?(Account) && to.is_a?(Counterparty)
          Transfers::Handlers::AccountAndCounterparty
        elsif from.is_a?(Counterparty) && to.is_a?(Goal)
          Transfers::Handlers::GoalAndCounterparty
        elsif from.is_a?(Goal) && to.is_a?(Counterparty)
          Transfers::Handlers::GoalAndCounterparty
        else
          raise Transfers::ProcessingError.new(
                  "#{transfer.id} does not have a handler"
                )
        end
    end

    def process(raise_errors: false)
      if transfer.processed_at.present?
        if raise_errors
          raise Transfers::AlreadyProcessedError.new(
                  "#{transfer.id} has already been processed"
                )
        else
          return false
        end
      end
      validate_transfer
      transfer.update(status: 'submitting')
      begin
        handler.new(transfer: transfer).process
      rescue FailedTransferError => e
        raise e if raise_errors
      rescue InsufficientGoalFundsError, AlreadyProcessedError => e
        raise e if raise_errors
      rescue ProcessingError => e
        raise e if raise_errors
      ensure
        post_process
      end

      transfer
    end

    def post_process
      transfer.update(processed_at: Time.now.utc) unless transfer.processed_at
      if transfer.recurring_transfer&.active?
        transfer.recurring_transfer.create_next_transfer
      end
      DigestAssigner.new(transfer: transfer).process

      if transfer.context == PaySomeone::Query::CONTEXT &&
           transfer.status.in?(%w[pending sent])
        PaySomeone::NotifyRecipientsJob.perform_later(
          obj_type: 'Transfer', obj_id: transfer.id
        )
      end
    end
  end
end
