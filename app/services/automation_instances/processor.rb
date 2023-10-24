module AutomationInstances
  class Processor
    attr_reader :automation_instance,
                :transfers,
                :skip_notifications,
                :manual_processor,
                :idempotency_key
    attr_accessor :errors

    delegate :automation_rule,
             :automation,
             :status,
             :automation_disbursements,
             :pending?,
             to: :automation_instance

    def initialize(
      automation_instance:,
      skip_notifications: false,
      manual_processor: nil,
      idempotency_key: nil
    )
      @automation_instance = automation_instance
      @skip_notifications = skip_notifications
      @manual_processor = manual_processor
      @errors = []
      @transfers = []
      @idempotency_key =
        idempotency_key || "automation_processing_#{automation_instance.id}"
    end

    def capture_disbursements
      # a automation instance may have the disbursements pre-captured and/or
      # edited by the user. In such cases, we do not want to overwrite
      return if automation_disbursements.present?

      # if disbursements have not been captured, capture it from the current
      # state of the rule.
      automation_rule.automation_disbursements.map do |ad|
        automation_instance.automation_disbursements.create(
          target: ad.target,
          amount_in_cents: ad.amount_in_cents,
          transfer_context: ad.transfer_context,
          zeta_payee_id: ad.zeta_payee_id,
          priority: ad.priority
        )
      end
    end

    def process
      RedisMutex.with_lock(idempotency_key) do
        # fallback to ensure we have a next instance
        Canary::Feeder.trigger(
          'automation_rules.next_instance_checker',
          {
            id: automation_rule.id,
            async: true,
            wait_until: 5.minutes.from_now
          }
        )

        # ensure idempotency
        begin
          IdempotencyKey.create(key: idempotency_key, location: self.class.name)
        rescue ActiveRecord::RecordNotUnique
          @errors << {
            idempotency_key: 'Automation has already been processed'
          }
          return false
        end

        capture_disbursements
        validate
        if errors.present?
          record_errors
          return false
        end

        process_disbursements
        automation_instance.update(
          processed_at: Time.current,
          status: 'sent',
          manual_processor: manual_processor
        )

        if errors.present?
          record_errors
          return false
        end
        send_notifications unless skip_notifications
        automation_rule.create_automation_instances
      end
    end

    def record_errors
      ErrorLog.create(
        message: 'Automation instance processing failed',
        data: errors,
        source: automation_instance
      )
    end

    def validate
      if !automation.active?
        @errors << { automation: 'Automation is not active' }
      end
      @errors << { status: 'Automation is not pending processing' } if !pending?
      if automation_instance.processed_at.present?
        @errors << { processed_at: 'Automation has already been processed' }
      end
      if automation_rule.deleted?
        @errors << { automation_rule: 'Automation rule has been deleted' }
      end
    end

    private

    def process_disbursements
      process_lunchlady_disbursements if automation.lunchlady?
      process_user_defined_disbursements if automation.user_defined?
    end

    def process_lunchlady_disbursements
      # TODO: Rework this once the UserDefined automations are added - better
      # implementation in https://github.com/AskZeta/wasabi-platform/pull/1282
      internal_books, other_accounts =
        AutomationInstances::DisbursementStrategies::Lunchlady
          .new(
            automation_instance: automation_instance,
            trigger_tx: automation_instance.tran
          )
          .disbursement_amounts
          .partition { |da| da[:disbursement].target.is_a?(Subaccount) }

      internal_xfer =
        Transfer.create(
          from: automation.account,
          to: automation.account,
          amount_in_cents: internal_books.sum { |d| d[:recommended_amount] },
          process_on: Date.today,
          creator: automation.creator,
          source: automation_instance,
          service: Transfer::ON_DEMAND_SERVICE,
          process_now: true
        )

      unless internal_xfer.persisted?
        internal_books.each do |d|
          d[:disbursement].update(
            error_message: internal_xfer.errors.full_messages.join(', '),
            fulfillment_status: AutomationDisbursement::ERROR,
            priority: d[:priority]
          )
        end
        @errors << { 'internal_book_transfer' => internal_xfer.errors }
        return false
      end

      internal_xfer.disbursements.create(
        creator: automation.creator,
        effects:
          internal_books.map do |d|
            d[:disbursement].update(
              transfer_id: internal_xfer.id,
              fulfillment_status: d[:fulfillment_status],
              realized_amount_in_cents: d[:recommended_amount],
              priority: d[:priority]
            )
            {
              'to_type' => d[:disbursement].target_type,
              'to_id' => d[:disbursement].target_id,
              'amount_in_cents' => d[:recommended_amount]
            }
          end
      )
      processor = Transfers::Processor.new(transfer: internal_xfer)
      processor.process
      @transfers << internal_xfer.reload

      other_accounts.each do |da|
        xfer =
          Transfer.create(
            from: automation.account,
            to: da[:disbursement].target,
            amount_in_cents: da[:recommended_amount],
            process_on: Date.today,
            creator: automation.creator,
            source: automation_instance,
            service: Transfer::ON_DEMAND_SERVICE,
            context: da[:disbursement].transfer_context,
            zeta_payee_id: da[:disbursement].zeta_payee_id
          )

        unless xfer.persisted?
          da[:disbursement].update(
            error_message: xfer.errors.full_messages.join(', '),
            fulfillment_status: AutomationDisbursement::ERROR,
            priority: da[:priority]
          )
          @errors << {
            "#{da[:disbursement].target_type}##{da[:disbursement].target_id}" =>
              xfer.errors
          }
          next
        end
        @transfers << xfer
        da[:disbursement].update(
          transfer_id: xfer.id,
          fulfillment_status: da[:fulfillment_status],
          realized_amount_in_cents: da[:recommended_amount],
          priority: da[:priority]
        )

        # run this async for retry logic since its external ledger
        Transfers::SubmittalJob.perform_later(transfer_id: xfer.id)
      end
    end

    def process_user_defined_disbursements
      internal_books, other_accounts =
        AutomationInstances::DisbursementStrategies::UserDefined
          .new(
            automation_instance: automation_instance,
            trigger_tx: automation_instance.tran
          )
          .disbursement_amounts
          .partition { |da| da[:disbursement].target.is_a?(Subaccount) }

      process_internal_books(internal_books)
      process_other_account_xfers(other_accounts)
    end

    def process_internal_books(disbursements)
      return unless disbursements.present?
      xfer =
        Transfer.create(
          from: automation.account,
          to: automation.account,
          amount_in_cents: disbursements.sum { |d| d[:recommended_amount] },
          process_on: Date.today,
          creator: automation.creator,
          source: automation_instance,
          service: Transfer::ON_DEMAND_SERVICE,
          process_now: true
        )
      unless xfer.persisted?
        disbursements.each do |d|
          d[:disbursement].update(
            error_message: xfer.errors.full_messages.join(', '),
            fulfillment_status: AutomationDisbursement::ERROR
          )
        end
        @errors << { 'internal_book_transfer' => xfer.errors }
        return false
      end

      xfer.disbursements.create(
        creator: automation.creator,
        effects:
          disbursements.map do |d|
            d[:disbursement].update(
              fulfillment_status: d[:fulfillment_status],
              transfer_id: xfer.id,
              realized_amount_in_cents: d[:recommended_amount]
            )

            {
              'to_type' => d[:disbursement].target_type,
              'to_id' => d[:disbursement].target_id,
              'amount_in_cents' => d[:disbursement].realized_amount_in_cents
            }
          end
      )
      processor = Transfers::Processor.new(transfer: xfer)
      processor.process
      if xfer.reload.status.in?(Transfer::FAILED_STATUSES)
        @errors << { 'internal_book_transfer' => xfer.error_message }
        disbursements.each do |d|
          d[:disbursement].update(
            error_message: xfer.error_message,
            fulfillment_status: AutomationDisbursement::ERROR
          )
        end
      end
      @transfers << xfer
    end

    def process_other_account_xfers(disbursements)
      return unless disbursements.present?

      disbursements.each do |d|
        if d[:fulfillment_status] == AutomationDisbursement::ERROR
          d[:disbursement].update(
            error_message: 'No funds remaining to disburse.',
            fulfillment_status: d[:fulfillment_status],
            realized_amount_in_cents: d[:recommended_amount]
          )
          next
        end

        xfer =
          Transfer.create(
            from: automation.account,
            to: d[:disbursement].target,
            amount_in_cents: d[:recommended_amount],
            process_on: Date.today,
            creator: automation.creator,
            source: automation_instance,
            service: Transfer::ON_DEMAND_SERVICE,
            context: d[:disbursement].transfer_context,
            zeta_payee_id: d[:disbursement].zeta_payee_id
          )

        unless xfer.persisted?
          d[:disbursement].update(
            error_message: xfer.errors.full_messages.join(', '),
            fulfillment_status: AutomationDisbursement::ERROR,
            realized_amount_in_cents: 0
          )
          @errors << {
            "#{d[:disbursement].target_type}##{d[:disbursement].target_id}" =>
              xfer.errors
          }
          next
        end

        d[:disbursement].update(
          fulfillment_status: d[:fulfillment_status],
          transfer_id: xfer.id,
          realized_amount_in_cents: d[:recommended_amount]
        )
        @transfers << xfer

        # run this async for retry logic since its external ledger
        Transfers::SubmittalJob.perform_later(transfer_id: xfer.id)
      end
    end

    def send_notifications
      return if skip_notifications
      automation
        .account
        .owners
        .each do |owner|
          ActivityEvent.create(
            event: Activity::AutomationPlus::AutomationSucceeded::EVENT,
            user: owner,
            meta: {
              automation_instance_id: automation_instance.id,
              team_id: automation.account.team.id
            }
          )
        end
    end
  end
end
