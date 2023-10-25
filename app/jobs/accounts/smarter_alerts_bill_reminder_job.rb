module Accounts
  class SmarterAlertsBillReminderJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        # send notifications for bills that are breadline underfunded
        # that are due in 5 days
      else
        Account
          .joins(teams: { team_features: :enabled_feature_accesses })
          .where(
            teams: {
              team_features: {
                name: TeamFeature::SMARTER_ALERTS
              }
            }
          )
          .where.not(
            teams: {
              team_features: {
                feature_accesses: {
                  id: nil
                }
              }
            }
          )
          .select(:id)
          .map { |a| self.class.perform_later(id: a.id) }
      end
    end
  end
end
