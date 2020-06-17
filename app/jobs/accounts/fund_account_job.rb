module Accounts
  class FundAccountJob < ActiveJob::Base
    queue_as :low

    # unfunded accounts created 14 days ago
    def perform
      Account.where(
        created_at: 14.days.ago.beginning_of_day..14.days.ago.end_of_day,
        initially_funded_at: nil
      ).map do |account|
        account.users.map do |user|
          AccountMailer.fund_account(user: user).deliver
        end
      end
    end
  end
end
