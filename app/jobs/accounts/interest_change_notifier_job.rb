module Accounts
  class InterestChangeNotifierJob < ActiveJob::Base
    queue_as :low

    def perform(account_id:)
      account = Account.not_closed.not_demo.find_by(id: account_id)
      return unless account
      account.users.each do |user|
        AccountMailer.interest_rate_change(user: user).deliver
      end
    end
  end
end
