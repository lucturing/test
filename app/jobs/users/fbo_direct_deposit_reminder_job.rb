module Users
  class FboDirectDepositReminderJob < ActiveJob::Base
    queue_as :low

    def perform
      cards =
        Card.where(
          activated_at:
            Date.yesterday.beginning_of_day..Date.yesterday.end_of_day
        ).physical
      cards.map do |card|
        FboOptInMailer.direct_deposit_reminder(user: card.user).deliver
      end
    end
  end
end
