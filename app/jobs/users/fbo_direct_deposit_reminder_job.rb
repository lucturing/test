module Users
  class FboDirectDepositReminderJob < ActiveJob::Base
    queue_as :low

    def perform
      cards = Card.where(activated_at: Date.yesterday)
      cards.map do |card|
        FboOptInMailer.DirectDepositReminder(user: card.user).deliver
      end
    end
  end
end
