module Accounts
  class EnvironmentSetupJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        account = Account.find_by(id: id)
        Accounts::EnvironmentSetup.new(account: account).process
      else
        Account
          .not_closed
          .where(environment_setup_at: nil)
          .pluck(:id)
          .map { |id| Accounts::EnvironmentSetupJob.perform_later(id: id) }
      end
    end
  end
end
