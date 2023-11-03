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

    def internal_book_disbursements
      @internal_book_disbursements ||=
        automation_disbursements
          .select { |d| d.target.is_a?(Subaccount) }
          .map do |d|
            obj = d.target

            if d.target.active?
              d
            else
              error_message =
                if d.target.is_a?(Goal)
                  'Can only transfer to active goals.'
                elsif d.target.is_a?(BillReserve)
                  'Can only transfer to active flex bills.'
                end

              update_disbursement_result(
                disbursement: d,
                error_message: error_message
              )
              nil
            end
          end
          .compact
    end

    def external_book_disbursements
      @external_book_disbursements ||=
        automation_disbursements
          .select { |d| d.target_type.in?(%w[Account]) }
          .map do |d|
            return nil if d.target_id.to_i == automation.account_id
            obj = d.target

            if obj
              unless obj.closed?
                d
              else
                update_disbursement_result(
                  disbursement: d,
                  error_message: 'Can only transfer to open accounts.'
                )
                nil
              end
            else
              update_disbursement_result(
                disbursement: d,
                error_message: 'Could not find an account to transfer to.'
              )
              nil
            end
          end
          .compact
    end

    def ach_disbursements
      @ach_disbursements ||=
        automation_disbursements
          .where(target_type: 'Counterparty')
          .select do |d|
            obj = d.target

            if obj
              if obj.blacklisted?
                update_disbursement_result(
                  disbursement: d,
                  error_message:
                    'This linked account is not currently eligible for transfers.'
                )

                nil
              else
                d
              end
            else
              update_disbursement_result(
                disbursement: d,
                error_message: 'Could not find a linked account to transfer to.'
              )

              nil
            end
          end
          .compact
    end

    private

    def process_disbursements
      if automation.lunchlady?
        process_lunchlady_disbursements
      else
        process_internal_books
        process_external_books
        process_aches
      end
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

    def process_internal_books
      return unless internal_book_disbursements.present?
      xfer =
        Transfer.create(
          from: automation.account,
          to: automation.account,
          amount_in_cents: internal_book_disbursements.sum(&:amount_in_cents),
          process_on: Date.today,
          creator: automation.creator,
          source: automation_instance,
          service: Transfer::ON_DEMAND_SERVICE,
          process_now: true
        )
      unless xfer.persisted?
        internal_book_disbursements.update_all(
          error_message: xfer.errors.full_messages.join(', ')
        )
        @errors << { 'internal_book_transfer' => xfer.errors }
        return false
      end

      xfer.disbursements.create(
        creator: automation.creator,
        effects:
          internal_book_disbursements.map do |d|
            {
              'to_type' => d.target_type,
              'to_id' => d.target_id,
              'amount_in_cents' => d.amount_in_cents
            }
          end
      )
      processor = Transfers::Processor.new(transfer: xfer)
      processor.process
      internal_book_disbursements.map { |d| d.update(transfer_id: xfer.id) }
      @transfers << xfer.reload
    end

    def process_external_books
      return unless external_book_disbursements.present?

      external_book_disbursements.each do |d|
        xfer =
          Transfer.create(
            from: automation.account,
            to: d.target,
            amount_in_cents: d.amount_in_cents,
            process_on: Date.today,
            creator: automation.creator,
            source: automation_instance,
            service: Transfer::ON_DEMAND_SERVICE,
            context: d.transfer_context,
            zeta_payee_id: d.zeta_payee_id
          )
        unless xfer.persisted?
          d.update(error_message: xfer.errors.full_messages.join(', '))
          @errors << { "#{d.target_type}##{d.target_id}" => xfer.errors }
          next
        end
        @transfers << xfer
        d.update(transfer_id: xfer.id)

        # run this async for retry logic since its external ledger
        Transfers::SubmittalJob.perform_later(transfer_id: xfer.id)
      end
    end

    def process_aches
      return unless ach_disbursements.present?

      ach_disbursements.each do |d|
        xfer =
          Transfer.create(
            from: automation.account,
            to: d.target,
            amount_in_cents: d.amount_in_cents,
            process_on: Date.today,
            creator: automation.creator,
            source: automation_instance,
            service: Transfer::ON_DEMAND_SERVICE
          )
        unless xfer.persisted?
          d.update(error_message: xfer.errors.full_messages.join(', '))
          @errors << { "#{d.target_type}##{d.target_id}" => xfer.errors }
          next
        end
        @transfers << xfer
        d.update(transfer_id: xfer.id)

        # run this async for retry logic since its external ledger
        Transfers::SubmittalJob.perform_later(transfer_id: xfer.id)
      end
    end

    def update_disbursement_result(
      disbursement:,
      transfer_id: nil,
      error_message: nil
    )
      disbursement.update(
        error_message: error_message,
        transfer_id: transfer_id
      )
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
