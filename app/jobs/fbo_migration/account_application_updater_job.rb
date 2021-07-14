module FboMigration
  class AccountApplicationUpdaterJob < ActiveJob::Base
    queue_as :low

    def perform(account_application_id:, team_id:)
      application = AccountApplication.find_by(id: account_application_id)
      return if application&.account.present?

      FboMigration::Accounts::ApplicationChecker.new(
        account_application: application, team_id: team_id
      ).process

      account = application.reload&.account
      raise SafeJobRetryError unless account.present?
    end
  end
end
