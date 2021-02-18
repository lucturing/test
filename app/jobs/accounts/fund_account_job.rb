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
        next if Transfer.where(creator_id: account.user_ids).exists?
        account.users.map do |user|
          ActivityEvent.create(
            event: 'account_not_yet_funded',
            user: user,
            meta: { id: account.id }
          )
        end
      end
    end

    def send_fifteen_day
      Account.not_demo.where(
        created_at: 15.days.ago.beginning_of_day..15.days.ago.end_of_day,
        initially_funded_at: nil
      ).map do |account|
        next if Transfer.where(creator_id: account.user_ids).exists?
        account.users.map do |user|
          ActivityEvent.create(
            event: 'account_not_yet_funded',
            user: user,
            meta: { id: account.id }
          )
        end
      end
    end
  end
end
