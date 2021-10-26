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
          Counterparties::PlaidBalanceUpdaterJob.perform_later(id: cp.id)
        end
      ExternalAccount
        .not_deleted
        .where(creator_id: [user.id, user.partner&.id])
        .map(&:update_from_source)
    end
  end
end
