module Cards
  class ActivationReminderJob < ActiveJob::Base
    queue_as :low

    def perform
      Account.not_demo.where(
        created_at: 8.days.ago.beginning_of_day..8.days.ago.end_of_day
      ).where(first_debited_at: nil).includes(:cards).map do |account|
        account.cards.map do |card|
          ActivityEvent.create(
            user: card.user,
            event: 'card_awaiting_activation',
            meta: { id: card.id }
          )
        end
      end
    end
  end
end
