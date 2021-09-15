module Mailers
  class FboDirectDepositReminderJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      cir = CardIssueRecord.find_by(id: id)
      return unless cir && cir.activated_at == Date.yesterday
      FboOptInMailer.DirectDepositReminder(user: cir.user).deliver
    end
  end
end
