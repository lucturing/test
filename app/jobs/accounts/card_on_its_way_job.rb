module Accounts
  class CardOnItsWayJob < ActiveJob::Base
    queue_as :low

    def perform
      Account.not_demo.where(
        created_at: 1.days.ago.beginning_of_day..1.days.ago.end_of_day
      ).map do |account|
        account.users.map do |user|
          ActivityEvent.create(
            user: user,
            event: 'account_card_on_its_way',
            meta: { id: account.id }
          )
        end
      end
    end
  end
end
