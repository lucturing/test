module Transfers
  class Creator
    include ::TransferrableDisbursements
    include ::TransferrableLookup
    include ::TransferrableValidations
    include ::SchedulingValidations

    attr_reader :data, :user, :obj, :errors

    delegate :from_id,
             :from_type,
             :to_id,
             :to_type,
             :amount_in_cents,
             :service,
             :process_at,
             :process_now,
             to: :data

    alias transfer obj

    def initialize(data:, user:)
      @data = OpenStruct.new(data.merge(creator: user))
      @user = user
      @errors = []
      @obj =
        Transfer.new(
          data.to_h.except(:disbursements).merge(
            process_at: format_date(data[:process_at]), creator: user
          )
        )
      self
    end

    def format_date(date)
      d = DateTime.parse(date)
      DateTime.parse(
        "#{d.strftime('%Y-%m-%d')} #{Treasury::Ach::TIME_WINDOW}"
      ) - Transfers::Processor::HOURS_BEFORE_TP_BATCH.hours
    rescue StandardError
      @errors <<
        { field: 'process_at', error: 'must be a valid ISO8601 format' }
    end

    def create
      validate_from
      validate_to
      validate_process_at
      validate_amount
      validate_conflicts unless obj.book?

      if errors.empty?
        obj.save if obj.valid?

        if obj.persisted?
          create_disbursements
          handle_processing if obj.book? && process_now

          if from_type == 'Counterparty'
            if to_type == 'Account'
              obj.to.issue_cards unless obj.to.cards_issued?
            elsif to_type == 'Goal'
              account = obj.creator.accounts.last
              account.issue_cards unless account.cards_issued?
            end
          end
        else
          obj.errors.messages.map do |attr, value|
            @errors << { field: attr.to_s, error: value.join(', ') }
          end
        end
      end
      obj
    end

    def handle_processing
      obj.update(process_at: Time.now.utc)
      Processor.new(transfer: obj).process(raise_errors: true)
    rescue FailedTransferError => e
      @errors << { field: 'from', error: e.message }
    rescue InsufficientGoalFundsError => e
      @errors << { field: 'amountInCents', error: e.message }
    end
  end
end
