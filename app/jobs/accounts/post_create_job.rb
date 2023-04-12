module Accounts
  class PostCreateJob < ActiveJob::Base
    queue_as :medium

    def perform(id:)
      account = Account.find_by(id: id)
      Accounts::PostCreator.new(account: account).process
    end
  end
end
