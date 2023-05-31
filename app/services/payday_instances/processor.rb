module PaydayInstances
  class Processor
    attr_reader :payday_instance, :errors, :transfers

    delegate :paycheck_rule,
             :paycheck,
             :status,
             :disbursements,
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
      return if disbursements.present?

      # if disbursements have not been captured, capture it from the current
      # state of the rule.
      payday_instance.update(disbursements: paycheck_rule.disbursements)
    end

    def disbursement_results
      return @disbursement_results if @disbursement_results

      # must deep dupe to avoid modifying the original array
      @disbursement_results = []
      disbursements.map { |d| @disbursement_results << d.dup }

      @disbursement_results.map do |d|
        d['transfer_id'] = nil
        d['error_message'] = nil
      end
      @disbursement_results
    end

    def update_disbursement_result(
      transfer_id: nil,
      error_message: nil,
      disbursement:
    )
      disbursement_results.map do |d|
        if d['to_id'] == disbursement['to_id'] &&
             d['to_type'] == disbursement['to_type']
          d['transfer_id'] = transfer_id
          d['error_message'] = error_message
          d
        else
          d
        end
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
        payday_instance.update(
          processed_at: Time.current,
          status: 'sent',
          results: disbursement_results
        )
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
      @errors << { status: 'Payday is not pending processing' } if !pending?
      if payday_instance.processed_at.present?
        @errors << { processed_at: 'Payday has already been processed' }
      end
      if paycheck_rule.deleted?
        @errors << { paycheck_rule: 'Paycheck rule has been deleted' }
      end
      @errors << { paycheck: 'Paycheck is not active' } if !paycheck.active?
    end

    def internal_book_disbursements
      @internal_book_disbursements ||=
        disbursements
          .select { |d| d['to_type'].in?(%w[Subaccount Goal BillReserve]) }
          .map do |d|
            obj =
              if d['to_type'] == 'Subaccount'
                paycheck.account.subaccounts.active.find_by(id: d['to_id'])
              elsif d['to_type'] == 'Goal'
                paycheck.account.subaccounts.active.goal.find_by(id: d['to_id'])
              elsif d['to_type'] == 'BillReserve'
                paycheck.account.subaccounts.active.bill_reserve.find_by(
                  id: d['to_id']
                )
              end
            if obj
              d
            else
              error_message =
                if d['to_type'] == 'Goal'
                  'Can only transfer to active goals.'
                elsif d['to_type'] == 'BillReserve'
                  'Can only transfer to flex bills.'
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
        disbursements
          .select { |d| d['to_type'].in?(%w[Account]) }
          .map do |d|
            return nil if d['to_id'].to_i == paycheck.account_id
            obj =
              Account
                .joins(:account_ownerships)
                .where(
                  account_ownerships: {
                    user: paycheck.creator.me_and_partners
                  }
                )
                .find_by(id: d['to_id'])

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
        disbursements
          .select { |d| d['to_type'].in?(%w[Counterparty]) }
          .select do |d|
            obj =
              Counterparty
                .where(creator: paycheck.creator.me_and_partners)
                .find_by(id: d['to_id'])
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
          amount_in_cents:
            internal_book_disbursements.map { |e| e['amount_in_cents'] }.sum,
          process_on: Date.today,
          creator: paycheck.creator,
          source: payday_instance,
          service: Transfer::ON_DEMAND_SERVICE,
          process_now: true
        )
      unless xfer.persisted?
        @errors << { 'internal_book_transfer' => xfer.errors }
        return false
      end

      xfer.disbursements.create(
        creator: paycheck.creator,
        effects: internal_book_disbursements
      )
      processor = Transfers::Processor.new(transfer: xfer)
      processor.process
      internal_book_disbursements.map do |d|
        update_disbursement_result(disbursement: d, transfer_id: xfer.id)
      end
      @transfers << xfer.reload
    end

    def process_external_books
      return unless external_book_disbursements.present?

      external_book_disbursements.each do |data|
        to = paycheck.creator.accounts.find_by(id: data['to_id'])
        next unless to

        xfer =
          Transfer.create(
            from: paycheck.account,
            to: to,
            amount_in_cents: data['amount_in_cents'],
            process_on: Date.today,
            creator: paycheck.creator,
            source: payday_instance,
            service: Transfer::ON_DEMAND_SERVICE
          )
        unless xfer.persisted?
          @errors << { "#{data['to_type']}##{data['to_id']}" => xfer.errors }
          next
        end
        @transfers << xfer
        update_disbursement_result(disbursement: data, transfer_id: xfer.id)

        # run this async for retry logic since its external ledger
        Transfers::SubmittalJob.perform_later(transfer_id: xfer.id)
      end
    end

    def process_aches
      return unless ach_disbursements.present?

      ach_disbursements.each do |data|
        to =
          Counterparty
            .where(creator: paycheck.creator.me_and_partners)
            .find_by(id: data['to_id'])
        next unless to

        xfer =
          Transfer.create(
            from: paycheck.account,
            to: to,
            amount_in_cents: data['amount_in_cents'],
            process_on: Date.today,
            creator: paycheck.creator,
            source: payday_instance,
            service: Transfer::ON_DEMAND_SERVICE
          )
        unless xfer.persisted?
          @errors << { "#{data['to_type']}##{data['to_id']}" => xfer.errors }
          next
        end
        @transfers << xfer
        update_disbursement_result(disbursement: data, transfer_id: xfer.id)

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
