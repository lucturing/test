module Accounts
  class Updater
    def self.ids_to_update
      # I want every account to update every 4 hours
      # This job runs every 20 mins
      if Account.count < 50
        Account
          .not_demo
          .not_closed
          .where.not(last_updated_at: nil)
          .select(:id)
          .pluck(:id)
      else
        Account
          .not_demo
          .not_closed
          .where('last_updated_at <= ?', 4.hours.ago)
          .order(:last_updated_at)
          .limit((Account.count.to_f / 4 * 60 / 20).ceil)
          .select(:id)
          .pluck(:id)
      end
    end

    def self.enqueue
      enqueued = []
      Account
        .not_demo
        .not_closed
        .where(last_updated_at: nil)
        .select(:id)
        .pluck(:id)
        .map do |id|
          UpdaterJob.perform_later(account_id: id)
          enqueued << id
        end

      ids_to_update.map do |id|
        UpdaterJob.perform_later(account_id: id) unless enqueued.include?(id)
      end
    end

    attr_accessor :account

    def initialize(account:)
      @account = account
    end

    def process(force_refresh:, balance_only: false)
      Accounts::Balance
        .new(account: account)
        .fetch(force_refresh: force_refresh)

      unless balance_only
        ::Accounts::Holds.new(account: account).refresh

        trans_from_time =
          if account.last_transaction_posted_at
            account.last_transaction_posted_at -
              ::Transactions::Sync::BUFFER_DAYS.days
          else
            account.created_at.beginning_of_day
          end

        ::Transactions::Sync
          .new(account: account)
          .process(from: trans_from_time)
      end

      if account.reload.pending_close? && account.last_available_balance <= 0 &&
           account.last_current_balance <= 0
        Accounts::Closer.new(account: account, by: Admin.system_account)
          .mark_closed
      end

      account.update(last_updated_at: Time.now.utc)
    end
  end
end
