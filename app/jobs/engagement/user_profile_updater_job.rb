module Engagement
  class UserProfileUpdaterJob < ActiveJob::Base
    # 6 minute overlap in case we missed some last round
    RECALC_WINDOW_HOURS = 4.1
    queue_as :ultralow

    def perform(user_id: nil)
      if user_id
        Engagement::UserEngagementUpdater.new(user: User.find(user_id)).process
      else
        User
          .joins(:accounts)
          .where(
            accounts: {
              status: 'open',
              updated_at: RECALC_WINDOW_HOURS.hours.ago..Time.current
            }
          )
          .select(:id)
          .find_each { |user| self.class.perform_later(user_id: user.id) }
      end
    end
  end
end
