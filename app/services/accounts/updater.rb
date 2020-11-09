module Accounts
  class Updater
    def self.ids_to_update
      # I want every account to update every 4 hours
      # This job runs every 20 mins
      if Account.count < 50
        Account.not_demo.where.not(last_updated_at: nil).select(:id).pluck(:id)
      else
        Account.not_demo.where('last_updated_at <= ?', 4.hours.ago).order(
          :last_updated_at
        ).limit((Account.count.to_f / 4 * 60 / 20).ceil).select(:id).pluck(:id)
      end
    end

    def self.enqueue
      enqueued = []
      Account.not_demo.where(last_updated_at: nil).select(:id).pluck(:id)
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

    def process
      Accounts::Balance.new(account: account).fetch
      trans_from_time =
        if account.last_transaction_posted_at
          account.last_transaction_posted_at -
            ::Transactions::Sync::BUFFER_DAYS.days
        else
          account.created_at.beginning_of_day
        end

      ::Transactions::Sync.new(account: account).process(from: trans_from_time)
      ::Accounts::Holds.new(account: account).refresh
    end
  end
end
