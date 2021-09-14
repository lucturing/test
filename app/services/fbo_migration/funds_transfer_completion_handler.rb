module FboMigration
  class FundsTransferCompletionHandler
    attr_reader :tx, :account
    def initialize(tx:)
      @tx = tx
      @account = tx.account
    end

    def process
      return unless tx.credit? && !account.funded?
      return unless transaction_matches_migration_transfer

      replenishment_service =
        FboMigration::SubaccountBalanceReplenisher.new(account: account)
      replenishment_service.process
      if replenishment_service.all_subaccounts_replenished?
        account.users.each do |user|
          ActivityEvent.create(
            user: user,
            event: Activity::FboMigration::GoalReplenishmentSucceeded::EVENT
          )
        end
      else
        account.users.each do |user|
          ActivityEvent.create(
            user: user,
            event: Activity::FboMigration::GoalReplenishmentFailed::EVENT,
            meta: {
              unreplenished:
                replenishment_service.unreplenished_subaccounts.map(&:nickname)
            }
          )
        end
      end
    end

    private

    def transaction_matches_migration_transfer
      return false if migration_transfer.blank?

      # TODO: deposit heuristics
      migration_transfer.amount_in_cents == tx.amount_in_cents
    end

    def migration_transfer
      @migration_transfer ||=
        Transfer.zeta_ach.find_by(
          account: account.migrated_from,
          from: account.migrated_from,
          to: account
        )
    end
  end
end
