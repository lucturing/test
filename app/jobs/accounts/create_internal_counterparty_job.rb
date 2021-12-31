module Accounts
  class CreateInternalCounterpartyJob < ActiveJob::Base
    queue_as :low

    # It really shouldn't take too long
    sidekiq_options retry: 5

    def perform(id:)
      return if id == 2385 # this account is no bueno
      account = Account.find_by(id: id)
      raise SafeJobRetryError unless account.present?

      Accounts::CreateInternalCounterparty.new(account: account).create
    end
  end
end
