module Cards
  class UsageReminderJob < ActiveJob::Base
    DAYS_AGO = 30
    queue_as :low

    # modification only cards activated 10 days ago with no transaction
    def perform
      Card
        .where(
          created_at:
            DAYS_AGO.days.ago.beginning_of_day..DAYS_AGO.days.ago.end_of_day,
          last_transaction_at: nil
        )
        .physical
        .not_canceled
        .map do |card|
          if card.card_events.present? || card.account.closed? ||
               card.account.pending_close?
            next
          end
          ActivityEvent.create(
            user: card.user,
            event: 'use_card_reminder',
            meta: {
              id: card.id
            }
          )
        end
    end
  end
end
