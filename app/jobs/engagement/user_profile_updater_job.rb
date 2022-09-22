module Engagement
  class UserProfileUpdaterJob < ActiveJob::Base
    # 6 minute overlap in case we missed some last round
    RECALC_WINDOW_HOURS = 4.1
    queue_as :low

    def perform(user_id: nil)
      if user_id
        user = User.find(user_id)

        updater = Engagement::UserCalculator.new(user: user)
        unless updater.update_profile
          ErrorLog.create(
            location: "#{self.class.name}#perform",
            message: 'Could not update user EngagementProfile',
            data: {
              user_id: user.id,
              engagement_profile_id: user.engagement_profile&.id,
              errors: updater.engagement_record&.errors&.full_messages
            }
          )
        end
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
