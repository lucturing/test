module PaydayInstances
  class Processor
    attr_reader :payday_instance, :errors, :transfers

    delegate :paycheck_rule,
             :paycheck,
             :status,
             :automation_disbursements,
             :pending?,
             to: :payday_instance

    def initialize(payday_instance:)
      @payday_instance = payday_instance
      @errors = []
      @transfers = []
    end

    def capture_disbursements
      # a payday instance may have the disbursements pre-captured and/or
      # edited by the user. In such cases, we do not want to overwrite
      return if automation_disbursements.present?

      # if disbursements have not been captured, capture it from the current
      # state of the rule.
      paycheck_rule.automation_disbursements.map do |ad|
        payday_instance.automation_disbursements.create(
          target: ad.target,
          amount_in_cents: ad.amount_in_cents
        )
      end
    end

    def process
      key = "payday_processing_#{payday_instance.id}"
      RedisMutex.with_lock(key) do
        # fallback to ensure we have a next instance
        Canary::Feeder.trigger(
          'paycheck_rules.next_instance_checker',
          { id: paycheck_rule.id, async: true, wait_until: 5.minutes.from_now }
        )

        # ensure idempotency
        begin
          IdempotencyKey.create(key: key, location: self.class.name)
        rescue ActiveRecord::RecordNotUnique
          @errors << { idempotency_key: 'already processed' }
          return false
        end

        capture_disbursements
        validate
        if errors.present?
          record_errors
          return false
        end

        process_disbursements
        payday_instance.update(processed_at: Time.current, status: 'sent')

        if errors.present?
          record_errors
          return false
        end
        send_notifications
        paycheck_rule.create_payday_instances
      end
    end

    def record_errors
      ErrorLog.create(
        message: 'Payday instance processing failed',
        data: errors,
        source: payday_instance
      )
    end

    def validate
      @errors << { paycheck: 'Paycheck is not active' } if !paycheck.active?
      @errors << { status: 'Payday is not pending processing' } if !pending?
      if payday_instance.processed_at.present?
        @errors << { processed_at: 'Payday has already been processed' }
      end
      if paycheck_rule.deleted?
        @errors << { paycheck_rule: 'Paycheck rule has been deleted' }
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
                  'Can only transfer to flex bills.'
                end
              ErrorLog.create(
                location: "#{self.class}#internal_book_disbursements",
                message: error_message,
                source: payday_instance,
                data: {
                  disbursement_id: d.id,
                  obj_id: d.target_id,
                  obj_type: d.target_type
                }
              )

              # update_disbursement_result(
              #   disbursement: d,
              #   error_message: error_message
              # )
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
            return nil if d.target_id.to_i == paycheck.account_id
            obj = d.target

            if obj
              unless obj.closed?
                d
              else
                ErrorLog.create(
                  location: "#{self.class}#external_book_disbursements",
                  message: 'Can only transfer to open accounts.',
                  source: payday_instance,
                  data: {
                    disbursement_id: d.id,
                    obj_id: d.target_id,
                    obj_type: d.target_type
                  }
                )

                # update_disbursement_result(
                #   disbursement: d,
                #   error_message: 'Can only transfer to open accounts.'
                # )
                nil
              end
            else
              ErrorLog.create(
                location: "#{self.class}#external_book_disbursements",
                message: 'Could not find an account to transfer to.',
                source: payday_instance,
                data: {
                  disbursement_id: d.id,
                  obj_id: d.target_id,
                  obj_type: d.target_type
                }
              )

              # update_disbursement_result(
              #   disbursement: d,
              #   error_message: 'Could not find an account to transfer to.'
              # )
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
                # update_disbursement_result(
                #   disbursement: d,
                #   error_message:
                #     'This linked account is not currently eligible for transfers.'
                # )
                ErrorLog.create(
                  location: "#{self.class}#ach_disbursements",
                  message:
                    'This linked account is not currently eligible for transfers.',
                  source: payday_instance,
                  data: {
                    disbursement_id: d.id,
                    obj_id: obj.id,
                    obj_type: obj.class.name
                  }
                )

                nil
              else
                d
              end
            else
              # update_disbursement_result(
              #   disbursement: d,
              #   error_message: 'Could not find a linked account to transfer to.'
              # )
              ErrorLog.create(
                location: "#{self.class}#ach_disbursements",
                message: 'Could not find a linked account to transfer to.',
                source: payday_instance,
                data: {
                  disbursement_id: d.id,
                  obj_id: d.target_id,
                  obj_type: d.target_type
                }
              )
              nil
            end
          end
          .compact
    end

    private

    def process_disbursements
      process_internal_books
      process_external_books
      process_aches
    end

    def process_internal_books
      return unless internal_book_disbursements.present?
      xfer =
        Transfer.create(
          from: paycheck.account,
          to: paycheck.account,
          amount_in_cents: internal_book_disbursements.sum(&:amount_in_cents),
          process_on: Date.today,
          creator: paycheck.creator,
          source: payday_instance,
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
        creator: paycheck.creator,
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
            from: paycheck.account,
            to: d.target,
            amount_in_cents: d.amount_in_cents,
            process_on: Date.today,
            creator: paycheck.creator,
            source: payday_instance,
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

    def process_aches
      return unless ach_disbursements.present?

      ach_disbursements.each do |d|
        xfer =
          Transfer.create(
            from: paycheck.account,
            to: d.target,
            amount_in_cents: d.amount_in_cents,
            process_on: Date.today,
            creator: paycheck.creator,
            source: payday_instance,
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

    def send_notifications
      paycheck
        .account
        .owners
        .each do |owner|
          ActivityEvent.create(
            event: Activity::AutomationPlus::PaydaySucceeded::EVENT,
            user: owner,
            meta: {
              payday_id: payday_instance.id,
              team_id: paycheck.account.team.id
            }
          )
        end
    end
  end
end
