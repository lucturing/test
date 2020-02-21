module Cards
  class ActivationReminderJob < ActiveJob::Base
    queue_as :low

    def perform
      Card.unactivated.where('created_at <= ?', 5.days.ago).map do |card|
        ActivityEvent.create(
          user: card.account.user,
          event: 'card_awaiting_activation',
          meta: { card_id: card.id}
        )
      end
    end
  end
end
