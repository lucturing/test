module Accounts
  class Updater
    def self.enqueue
      # Update every account that hasnt been updated yet
      Account
        .not_demo
        .not_closed
        .open
        .where(last_updated_at: nil)
        .select(:id)
        .pluck(:id)
        .map { |id| LowUpdaterJob.perform_later(account_id: id) }

      # Update every account not updated in last 8 hours that has a funded balance
      # $0 accounts we're going to rely on a) the user opening their app or b) a webhook
      Account
        .not_demo
        .not_closed
        .open
        .where('last_updated_at <= ?', 8.hours.ago)
        .where('last_current_balance != 0')
        .order(:last_updated_at)
        .select(:id)
        .pluck(:id)
        .map { |id| LowUpdaterJob.perform_later(account_id: id) }

      Account
        .not_demo
        .where(closed_at: nil)
        .where.not(close_requested_at: nil)
        .select(:id)
        .pluck(:id)
        .map { |id| LowUpdaterJob.perform_later(account_id: id) }
    end

    def self.enqueue_closed
      # Update closed accounts for 45 days after theyve been closed.
      Account
        .not_demo
        .closed
        .where('closed_at > ?', 45.days.ago)
        .where('last_updated_at <= ?', 24.hours.ago)
        .select(:id)
        .pluck(:id)
        .map { |id| LowUpdaterJob.perform_later(account_id: id) }
    end

    attr_accessor :account, :force_refresh

    def initialize(account:, force_refresh: true)
      @account = account
      @force_refresh = force_refresh
    end

    def tp_data
      return @tp_data if @tp_data

      retry_count = 0
      @tp_data = account.tp_data(force_refresh:)
      while !@tp_data.try(:id) && retry_count < 5
        @tp_data = account.tp_data(force_refresh: true)
        retry_count += 1
      end
      @tp_data
    end

    def process
      return if account.pause_source_updates

      RedisMutex.with_lock("Accounts::Updater.process.#{account.id}") do
        return unless tp_data.try(:id)

        # snapshot latest balance
        account.updated_balance_data

        account.mask = tp_data.account_number.last(4) if tp_data.account_number
        account.tp_funded = tp_data.funded unless tp_data.funded.nil?
        account.tp_locked = tp_data.locked unless tp_data.locked.nil?

        if tp_data.status != account.status
          if (account.status == 'closed' || account.closed_at.present?) && tp_data.status != 'closed'
            account.reopen!
            SystemLog.create(
              source: account,
              event: 'account_reopened',
              message: 'This account was reopened by TP'
            )
          elsif tp_data.status
            account.status = tp_data.status
          end
        end
        update_incoming_aches
        update_cards_status
        update_card_events
        update_trans_data
        trigger_ach_automations
        update_bill_reserve_onboarding_status

        account.update(last_updated_at: Time.current)

        Fraud::AccountMccRestrictionUpdater.new(account:).process
        check_close_status
      end
    rescue RedisMutex::LockError
      nil
    end

    def trigger_ach_automations
      Transfer
        .where(
          account:,
          scheduled_settlement: (Time.current - 24.hours)..Time.current,
          provider: ::Transfer::ACH_KEY,
          from_type: Counterparty.name
        )
        .map do |transfer|
          transfer
            .trans
            .real
            .map do |tx|
              next if AutomationInstance.exists?(tran_id: tx.id)

              AutomationInstances::ProcessingQualifier
                .new(tx:)
                .matching_instances
                .map do |automation_instance|
                  tx.update(
                    related_automation_instance_id: automation_instance.id
                  )
                  automation_instance.process(tx:) # async by default
                  Transactions::HoldReleaser.new(tx:).process
                end
            end
        end
    end

    def update_bill_reserve_onboarding_status
      account.users.each do |user|
        account.update_bill_reserve_onboarding_status(user:)
      end
    end

    def trans_sync_range_start
      @trans_sync_range_start ||=
        (account.last_transaction_posted_at || account.created_at)
        .beginning_of_day - ::Transactions::Sync::BUFFER_DAYS.days
    end

    def update_trans_data
      ::Transactions::Sync.new(account:, from: trans_sync_range_start)
                          .process
    end

    def update_card_events
      CardEvents::Sync
        .new(account:)
        .process(from: trans_sync_range_start)
    end

    def update_incoming_aches
      IncomingAches::Sync.new(
        account_id: account.id,
        from: trans_sync_range_start
      ).process
    end

    def update_cards_status
      account
        .cards
        .not_canceled
        .where.not(status: Card::ACTIVE)
        .map { |card| Cards::UpdateJob.perform_later(id: card.id) }
    end

    def check_close_status
      unless account.pending_close? && account.status == 'closed' &&
             account.last_available_balance <= 0 &&
             account.last_current_balance <= 0
        return
      end

      Accounts::Closer.new(account:, by: Admin.system_account)
                      .mark_closed
    end
  end
end
