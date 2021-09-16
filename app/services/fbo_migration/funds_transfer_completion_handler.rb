module FboMigration
  class FundsTransferCompletionHandler
    attr_reader :tx, :account
    def initialize(tx:)
      @tx = tx
      @account = tx.account
    end

    def process
      return unless tx.credit?
      return if old_account.blank? || funding_transfer_complete?
      return unless transaction_matches_migration_transfer?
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

      mark_migrations_funding_complete
    end

    private

    def funding_transfer_complete?
      old_account&.fbo_pending_migrations&.any? do |m|
        m.funding_transfer_completed?
      end
    end

    def transaction_matches_migration_transfer?
      return false if migration_transfer.blank?

      # TODO: deposit heuristics
      migration_transfer.amount_in_cents == tx.amount_in_cents
    end

    def mark_migrations_funding_complete
      old_account.fbo_pending_migrations.update_all(
        funding_transfer_completed: true
      )
    end

    def migration_transfer
      @migration_transfer ||=
        if migration_transfer_id.present?
          Transfer.zeta_ach.find_by(id: migration_transfer_id)
        else
          nil
        end
    end

    def migration_transfer_id
      @migration_transfer_id ||=
        old_account&.fbo_pending_migrations&.first&.funding_transfer_id
    end

    def old_account
      @old_account ||= account.migrated_from
    end
  end
end
