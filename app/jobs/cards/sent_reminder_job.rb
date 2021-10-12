module Cards
  class SentReminderJob < ActiveJob::Base
    queue_as :low

    def perform
      CardIssueRecord
        .where(
          processed_at: 12.days.ago.beginning_of_day..12.days.ago.end_of_day
        )
        .map do |cir|
          next if cir.card_product&.virtual?
          CardMailer.sent_reminder(user: cir.user).deliver
        end
    end
  end
end
