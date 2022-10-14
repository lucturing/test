module Accounts
  class InterestChangeNotifierJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      account =
        Account.not_closed.not_pending_closure.find_by(
          id: id,
          interest_eligible: true
        )
      return unless account
      account.owners.each do |owner|
        AccountMailer.interest_rate_change(user: owner).deliver
      end
    end
  end
end
