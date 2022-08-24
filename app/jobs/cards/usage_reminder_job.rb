module Cards
  class UsageReminderJob < ActiveJob::Base
    DAYS_AGO = 30
    queue_as :low

    def perform
      Card
        .joins(:account)
        .where(
          created_at:
            DAYS_AGO.days.ago.beginning_of_day..DAYS_AGO.days.ago.end_of_day,
          last_transaction_at: nil,
          account: {
            closed_at: nil,
            close_requested_at: nil
          }
        )
        .physical
        .where.not(status: %w[terminated frozen])
        .map do |card|
          ActivityEvent.create(
            user: card.user,
            event: Activity::Cards::UseCardReminder::EVENT,
            meta: {
              id: card.id
            }
          )
        end
    end
  end
end
