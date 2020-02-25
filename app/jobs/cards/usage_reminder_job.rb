module Cards
  class UsageReminderJob < ActiveJob::Base
    DAYS_AGO = 10
    queue_as :low

    def perform
      Card.active.where('last_transaction_at < ?', 10.days.ago).map do |card|
        ActivityEvent.create(
          user: card.account.user,
          event: 'use_card_reminder',
          meta: { card_id: card.id }
        )
      end
    end
  end
end
