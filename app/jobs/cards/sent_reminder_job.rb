module Cards
  class SentReminderJob < ActiveJob::Base
    queue_as :low

    def perform
      CardIssueRecord
        .where(processed_at: 5.days.ago.beginning_of_day..5.days.ago.end_of_day)
        .map do |cir|
          next if cir.card_product&.virtual?
          next if cir.account.closed? || cir.account.pending_close?
          CardMailer.sent_reminder(user: cir.user).deliver
        end

      CardIssueRecord
        .where(
          processed_at: 20.days.ago.beginning_of_day..20.days.ago.end_of_day
        )
        .includes(:card)
        .map do |cir|
          next if cir.card_product&.virtual?
          next if CardEvent.where(card_id: cir.card.id).exists?
          next if cir.account.closed? || cir.account.pending_close?
          ActivityEvent.create(
            user: cir.card.user,
            event: 'use_card_reminder',
            meta: {
              id: cir.card.id
            }
          )
        end
    end
  end
end
