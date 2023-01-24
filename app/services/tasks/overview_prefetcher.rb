module Tasks
  class OverviewPrefetcher
    attr_reader :user

    def initialize(user:)
      @user = user
    end

    def process
      user
        .accounts
        .not_closed
        .map do |account|
          Accounts::Updater.new(account: account).process(force_refresh: true)

          # warm cache
          account.account_number
          account.routing_number
        end
      user
        .counterparties
        .active
        .visible
        .map do |cp|
          if cp.last_balance_updates_at.nil? ||
               cp.last_balance_updates_at < 24.hours.ago
            Counterparties::PlaidBalanceUpdaterJob.perform_later(id: cp.id)
          end
        end
      ExternalAccount
        .not_deleted
        .where(creator_id: user.me_and_partners.map(&:id))
        .map(&:update_from_source)
    end
  end
end
