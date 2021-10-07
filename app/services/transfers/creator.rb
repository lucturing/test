module Transfers
  class Creator
    include ::TransferrableDisbursements
    include ::TransferrableLookup
    include ::TransferrableValidations
    include ::SchedulingValidations

    attr_reader :data, :user, :obj, :errors, :source_ownership_overrider

    delegate :from_id,
             :from_type,
             :to_id,
             :to_type,
             :amount_in_cents,
             :service,
             :process_on,
             :process_now,
             to: :data

    alias transfer obj

    def initialize(data:, user:, source_ownership_overrider: nil)
      @data = OpenStruct.new(data.merge(creator: user))
      @user = user
      @source_ownership_overrider = source_ownership_overrider
      @errors = []
      build_transfer
      self
    end

    def build_transfer
      return @obj if @obj
      @obj =
        Transfer.new(
          data
            .to_h
            .except(:disbursements)
            .merge(
              process_on: format_date(data[:process_on]),
              creator: user,
              source_ownership_overrider: source_ownership_overrider
            )
        )

      @obj.ensure_provider_and_limit
      if @obj.zeta_ach?
        @obj.bypass_ach_limit = true
        @obj.service = Transfer::SAMEDAY_SERVICE
      end

      adjust_process_on

      @obj.account = @obj.account || @obj.involved_account
    end

    def adjust_process_on
      # This only applies to ACH credit and debit. not wires, instant books, internal books
      return if @obj.internal_book? && @obj.process_now
      return unless @obj.ach? && @obj.process_on == Date.today
      batch_type =
        if @obj.service == Transfer::SAMEDAY_SERVICE
          BatchTracker::SAMEDAY_TRANSFER_KEY
        else
          BatchTracker::STANDARD_TRANSFER_KEY
        end
      already_run_today =
        BatchTracker.exists?(schedule_date: process_on, batch_type: batch_type)
      @obj.process_on += 1.day if already_run_today
    end

    def format_date(date)
      Date.parse(date.to_s)
    rescue StandardError
      @errors << { field: 'process_on', error: 'must be a valid date' }
      date
    end

    def create
      validate_from unless source_ownership_overrider.is_a?(Admin)
      validate_to unless source_ownership_overrider.is_a?(Admin)

      validate_crossbank
      return if errors.present?
      validate_process_on
      validate_amount
      validate_conflicts unless obj.internal_book? || obj.bypass_ach_limit?

      if errors.empty?
        obj.save if obj.valid?

        if obj.persisted?
          create_disbursements
          schedule_risk_assessment if obj.ach_pull?
          handle_processing if obj.internal_book? && process_now

          if from_type == 'Counterparty'
            if to_type == 'Account'
              obj.to.issue_cards unless obj.to.cards_issued?
            elsif obj.to.is_a? Subaccount
              account = obj.to.account
              account.issue_cards unless account.cards_issued?
            end
          end
        else
          obj
            .errors
            .messages
            .map do |attr, value|
              @errors << { field: attr.to_s, error: value.join(', ') }
            end
        end
      end
      obj
    end

    def schedule_risk_assessment
      Fraud::AssessTransferRiskJob.perform_later(transfer_id: obj.id)
    end

    def handle_processing
      obj.update(process_on: Date.current)
      Processor.new(transfer: obj).process(raise_errors: true)
    rescue FailedTransferError => e
      @errors << { field: 'from', error: e.message }
    rescue InsufficientGoalFundsError => e
      @errors << { field: 'amountInCents', error: e.message }
    end
  end
end
