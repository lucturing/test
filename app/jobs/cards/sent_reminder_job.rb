module Cards
  class SentReminderJob < ActiveJob::Base
    queue_as :low

    def perform
      CardIssueRecord
        .where(processed_at: 5.days.ago.beginning_of_day..5.days.ago.end_of_day)
        .map do |cir|
          next if cir.card_product&.virtual?
          Mailchimp::Journeys.new(
            user: cir.user,
            journey_name: 'card_sent_reminder'
          ).process
        end

      CardIssueRecord
        .where(
          processed_at: 20.days.ago.beginning_of_day..20.days.ago.end_of_day
        )
        .includes(:card)
        .map do |cir|
          next if cir.card_product&.virtual?
          next if Tran.where(card_id: cir.card.id).exists?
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
