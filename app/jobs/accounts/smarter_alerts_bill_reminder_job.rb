module Accounts
  class SmarterAlertsBillReminderJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        # send notifications for bills that are breadline underfunded
        # that are due in 5 days
        account = Account.find_by(id: id)
        Accounts::SmarterAlertsBillNotifier.new(account: account).notify
      else
        Account
          .joins(team: :enabled_features)
          .where(team: { features: { name: TeamFeature::SMARTER_ALERTS } })
          .pluck(:id)
          .map { |id| self.class.perform_later(id: id) }
      end
    end
  end
end
