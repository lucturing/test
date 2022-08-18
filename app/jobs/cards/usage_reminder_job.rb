module Cards
  class UsageReminderJob < ActiveJob::Base
    DAYS_AGO = 30
    queue_as :low

    def perform
      Card
        .where(
          created_at:
            DAYS_AGO.days.ago.beginning_of_day..DAYS_AGO.days.ago.end_of_day,
          modality: 'physical',
          last_transaction_at: nil
        )
        .where.not(status: %w[terminated frozen])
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
