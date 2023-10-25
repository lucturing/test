module Transfers
  class Creator
    include ::TransferrableDisbursements
    include ::TransferrableLookup
    include ::TransferrableValidations
    include ::SchedulingValidations

    attr_reader :data, :user, :obj, :errors, :source_ownership_overrider

    delegate :context,
             :from_id,
             :from_type,
             :to_id,
             :to_type,
             :amount_in_cents,
             :service,
             :process_on,
             :process_now,
             :include_full_available_account_balance,
             :zeta_payee_id,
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

      @obj.account = @obj.account || @obj.involved_account

      meta_deriver =
        ::Transfers::MetaDeriver.new(
          from_type: from_type,
          from_id: from_id,
          user: obj.creator,
          requested_service: obj.service,
          account: obj.account
        )

      @obj.service = meta_deriver.derived_service
      @obj.require_balance_check = meta_deriver.require_balance_check

      @obj.ensure_provider_and_limit

      if @obj.zeta_ach?
        @obj.bypass_ach_limit = true
        @obj.service = Transfer::SAMEDAY_SERVICE
      elsif @obj.wire?
        @obj.service = Transfer::ON_DEMAND_SERVICE
      elsif @obj.check?
        @obj.service = Transfer::SAMEDAY_SERVICE
        @obj.memo = user.name.first(Transfer::MEMO_LIMIT) unless @obj.memo
        @obj.notes = @obj.notes&.first(Transfer::NOTES_LIMIT)
      end

      adjust_process_on
    end

    def adjust_process_on
      # This only applies to checks, ACH credit, and ACH debit. not wires, instant books, internal books
      if (@obj.internal_book? || @obj.check? || @obj.external_book?) &&
           @obj.process_now
        return
      end
      return unless (@obj.ach? || @obj.check?) && @obj.process_on <= Date.today
      already_run_today =
        BatchTracker.exists?(
          schedule_date: process_on,
          batch_type: BatchTracker.xfer_batch_type_for(@obj.service)
        )
      @obj.process_on += 1.day if already_run_today
    end

    def format_date(date)
      Date.parse(date.to_s)
    rescue StandardError
      @errors << { field: 'process_on', error: 'must be on a valid date' }
      date
    end

    def create
      validate_from unless source_ownership_overrider.is_a?(Admin)
      validate_to unless source_ownership_overrider.is_a?(Admin)

      validate_counterparty_risk_limitations

      return if errors.present?
      validate_process_on
      validate_amount
      validate_conflicts
      validate_recipient

      if errors.empty?
        obj.save if obj.valid?

        if obj.persisted?
          link_to_original_transfer
          create_disbursements
          schedule_risk_assessment if obj.ach_pull?
          if (obj.internal_book? || obj.check? || @obj.external_book?) &&
               process_now
            handle_processing
          end
          send_wire_notifications if obj.wire?
          if to.is_a?(BillReserve) || from.is_a?(BillReserve)
            send_underfunded_notification
          end

          if from_type == 'Counterparty'
            account = obj.account
            account.handle_after_funding
            unless account.first_transfer_scheduled_at
              account.update(first_transfer_scheduled_at: Time.current)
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

    def link_to_original_transfer
      return unless obj.original_transfer
      PossibleTran
        .where(transfer: obj.original_transfer, expired_at: nil)
        .update_all(expired_at: Time.current)
    end

    def send_underfunded_notification
      bill_reserves = [to, from].select { |obj| obj.is_a?(BillReserve) }

      bill_reserves.each do |bill_reserve|
        return unless bill_reserve.bill.underfunded_breadline?

        bill_reserve
          .bill
          .account
          .owners
          .select(&:team_member?)
          .each do |user|
            ActivityEvent.create(
              user: user,
              event: Activity::Bills::Underfunded::EVENT,
              meta: {
                bill_id: bill_reserve.bill.id,
                team_id: bill_reserve.bill.account.team.id
              }
            )
          end
      end
    end

    def send_wire_notifications
      Mailers::WireMailerJob.perform_later(
        transfer_id: obj.id,
        event: :wire_created
      )

      url = "https://jarvis.askzeta.com/wires/show?id=#{@obj.id}"
      SlackNotifier.send(
        "User ##{user.id} has just created a wire on Account ##{@obj.account.id} #{url}",
        eng: ENV.fetch('SERVER_ENV', 'development') != 'production'
      )
      Canary::Escalations::Cx.notify(
        summary: 'New Wire created',
        data: {
          url: url
        }
      )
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

    def current_from_balance_in_cents
      return nil unless from_type == 'Counterparty'
      @current_from_balance_in_cents ||=
        Counterparty.find_by(id: from_id)&.last_current_balance
    end

    def validate_recipient
      if context == PaySomeone::Query::ZETA_PAY_CONTEXT &&
           User.find_by(id: zeta_payee_id).blank?
        @errors << {
          field: 'zeta_payee_id',
          error: 'Must specify a recipient when sending a Zeta Pay transfer.'
        }
      end
    end

    def fee_eligible?
      return false unless obj
      obj.fee_eligible?
    end
  end
end
