module Accounts
  class CreateInternalCounterpartyJob < ActiveJob::Base
    queue_as :low

    # It really shouldn't take too long
    sidekiq_options retry: 5

    def perform(id:)
      account = Account.find_by(id: id)
      raise SafeJobRetryError unless account.present?

      Accounts::CreateInternalCounterparty.new(account: account).process
    end
  end
end
