# DEPRECATED: Retaining as reference for future account migrations
module FboMigration
  module Accounts
    class TeamAssigner
      class MigrationFailed < StandardError
      end

      attr_reader :account, :team
      def initialize(account:, team:)
        @account = account
        @team = team
      end

      def assign!
        ActiveRecord::Base.transaction do
          account.update!(team: team)
          old_team = team.migrated_from
          unless old_team.present?
            raise MigrationFailed,
                  "Cannot find miser Team to limit for Team #{team.id}"
          end

          old_account =
            old_team.accounts.miser.select(&:migration_to_started?).first
          unless old_account.present?
            raise MigrationFailed,
                  "Cannot complete migration for Account #{
                    account.id
                  }; miser account was not found."
          end
          old_account.complete_migration_to!(to: account)
        end
      end
    end
  end
end
