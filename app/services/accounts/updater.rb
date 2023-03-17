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
        .map { |id| UpdaterJob.perform_later(account_id: id) }

      # Update every account not updated in last 8 hours that has a funded balance
      # $0 accounts we're going to rely on a) the user opening their app or b) a webhook
      Account
        .not_demo
        .not_closed
        .open
        .where('last_updated_at <= ?', 8.hours.ago)
        .where('last_current_balance > 0')
        .order(:last_updated_at)
        .select(:id)
        .pluck(:id)
        .map { |id| UpdaterJob.perform_later(account_id: id) }
    end

    attr_accessor :account

    def initialize(account:)
      @account = account
    end

    def process(force_refresh:, balance_only: false)
      return if account.pause_source_updates
      RedisMutex.with_lock("Accounts::Updater.process.#{account.id}") do
        SystemLog.create(event: 'Account update triggered', object: account)
        update_balances(force_refresh: force_refresh)
        account.update(last_updated_at: Time.now.utc)

        unless balance_only
          update_cards_status
          update_card_events
          update_trans_data
        end

        tp_data = account.tp_data
        if tp_data&.status && tp_data.account_number.present?
          account.mask = tp_data.account_number.last(4) if tp_data
            .account_number
          if tp_data.status != account.status && account.status != 'closed'
            account.status = tp_data.status
          end
          account.tp_funded = tp_data.funded if tp_data.funded != nil
          account.tp_locked = tp_data.locked if tp_data.locked != nil

          Fraud::AccountMccRestrictionUpdater.new(account: account).process

          account.save
        end

        check_close_status
      end
    rescue RedisMutex::LockError
      nil
    end

    def update_balances(force_refresh:)
      Accounts::Balance
        .new(account: account)
        .fetch(force_refresh: force_refresh)
    end

    def trans_sync_range_start
      @trans_sync_range_start ||=
        (account.last_transaction_posted_at || account.created_at)
          .beginning_of_day - ::Transactions::Sync::BUFFER_DAYS.days
    end

    def update_trans_data
      ::Transactions::Sync.new(account: account, from: trans_sync_range_start)
        .process
    end

    def update_card_events
      CardEvents::Sync
        .new(account: account)
        .process(from: trans_sync_range_start)
    end

    def update_cards_status
      account
        .cards
        .not_canceled
        .where.not(status: Card::ACTIVE)
        .map { |card| Cards::UpdateJob.perform_later(id: card.id) }
    end

    def check_close_status
      return true if account.closed?
      return false unless account.pending_close?
      closed_condition =
        if account.tp_data.error.to_s.include?("#{account.tp_id} not found")
          true
        elsif account.status == 'closed' &&
              account.last_available_balance <= 0 &&
              account.last_current_balance <= 0
          true
        else
          false
        end

      if closed_condition
        Accounts::Closer.new(account: account, by: Admin.system_account)
          .mark_closed
      end
    end
  end
end
