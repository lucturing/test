module Cards
  class AttritionJob < ActiveJob::Base
    DAYS_AGO = 45
    queue_as :low

    def perform
      Card
        .where(
          last_transaction_at:
            DAYS_AGO.days.ago.beginning_of_day..DAYS_AGO.days.ago.end_of_day
        )
        .physical
        .where.not(status: %w[terminated frozen])
        .map do |card|
          if card.last_transaction_at.nil? || card.account.closed? ||
               card.account.pending_close?
            next
          end
          ActivityEvent.create(
            user: card.user,
            event: Activity::Cards::Attrition::EVENT,
            meta: {
              id: card.id
            }
          )
        end
    end
  end
end
