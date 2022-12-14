module Engagement
  class UserEngagementUpdater
    attr_reader :user, :updater

    delegate :update_profile, :engagement_record, to: :updater

    def initialize(user:)
      @user = user
      @updater = Engagement::UserCalculator.new(user: user)
    end

    def process
      update_engagement_data
      check_for_app_review
    end

    private

    def check_for_app_review
      return unless user.app_review_requests.empty?

      if engagement_record.likely_happy_camper?
        begin
          AppReviewRequest.create(user: user)
        rescue ActiveRecord::RecordNotUnique
          true
        end
      end
    end

    def update_engagement_data
      unless update_profile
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
    end
  end
end
