module Engagement
  class UserProfileUpdaterJob < ActiveJob::Base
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
          .select(:id)
          .find_each { |user| self.class.perform_later(user_id: user.id) }
      end
    end
  end
end
