module Accounts
  class UserDataUpdaterJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      account = Account.find_by(id:)
      return unless account

      Accounts::UserDataUpdater.new(account:).process
    end
  end
end
