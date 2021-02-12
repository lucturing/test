module Accounts
  class FundAccountJob < ActiveJob::Base
    queue_as :low

    def perform
      send_five_day
      send_fifteen_day
    end

    def send_five_day
      Account.not_demo.where(
        created_at: 5.days.ago.beginning_of_day..5.days.ago.end_of_day,
        initially_funded_at: nil
      ).map do |account|
        if Transfer.where(to: account).exists? ||
             CheckDeposit.where(to: account).exists?
          next
        end
        account.users.map do |user|
          ActivityEvent.create(event: 'account_not_yet_funded', user: user)
        end
      end
    end

    def send_fifteen_day
      Account.not_demo.where(
        created_at: 15.days.ago.beginning_of_day..15.days.ago.end_of_day,
        initially_funded_at: nil
      ).map do |account|
        if Transfer.where(to: account).exists? ||
             CheckDeposit.where(to: account).exists?
          next
        end
        account.users.map do |user|
          ActivityEvent.create(event: 'account_not_yet_funded', user: user)
        end
      end
    end
  end
end
