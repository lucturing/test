module Canary
  module Monitors
    module FboMigrations
      class AccountMigrationChecker
        attr_reader :account, :team, :account_application, :previous_account

        def initialize(account_application:, previous_account:)
          @previous_account = previous_account
          @account_application = account_application
          @account = account_application&.account
          @team = account&.team
        end

        def process
          return if account.blank?

          if account.migrated_from.blank? || team.migrated_from.blank? ||
               account.migrated_from != previous_account
            notify_sre(
              message: "Account ##{account.id} has not been migrated correctly"
            )
          end

          if !previous_account.team&.feature_limited
            notify_sre(
              message:
                "Team ##{previous_account.team.id} has not been feature limited"
            )
          end
        end

        def notify_sre(message:)
          ErrorLog.create(
            data: error_data,
            location: self.class,
            message: message,
            no_notify: true,
            source: account_application.id
          )

          Escalations::Sre.notify(message, error_data)
        end

        def error_data
          {
            id: account_application.id,
            previous_account_id: previous_account.id,
            previous_team_id: previous_account.team&.id,
            account_id: account.id,
            team_id: team&.id
          }
        end
      end
    end
  end
end
