module Resolvers
  class ProductTriggers < BaseResolver
    argument :app_version, String, required: true

    type Types::ProductTriggersType, null: false

    def resolve(app_version:)
      unless current_user.present?
        return(
          OpenStruct.new(
            show_pmf_survey: false,
            content_updates: [],
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      @app_version = app_version
      OpenStruct.new(
        show_pmf_survey: show_pmf_survey?,
        content_updates: content_updates,
        errors: []
      )
    end

    private

    attr_reader :app_version

    def content_updates
      @content_updates ||=
        Resolvers::ContentUpdates.new(
          object: nil, field: nil, context: { current_user: current_user }
        ).resolve(app_version: app_version)
    end

    def show_pmf_survey?
      return false if !meets_funding_threshold?

      alert_does_not_exist = !existing_alerts.exists?

      if alert_does_not_exist
        ActivityEvent.create(user: current_user, event: 'pmf_survey_triggered')
      end

      return false if content_updates.present?

      has_not_taken_survey_recently? && alert_does_not_exist
    end

    def meets_funding_threshold?
      funding_threshold = DateTime.current - 30.days
      current_user.accounts.where('initially_funded_at < ?', funding_threshold)
        .exists?
    end

    def has_not_taken_survey_recently?
      !current_user.survey_responses.where('updated_at >= ?', retake_threshold)
        .exists?
    end

    def retake_threshold
      @retake_threshold ||= DateTime.current - 65.days
    end

    def existing_alerts
      @existing_alerts ||=
        Alert.where(
          user: current_user, event: 'pmf_survey_triggered', expired_at: nil
        ).where('updated_at >= ?', retake_threshold).and(
          Alert.where(actioned_at: nil).or(Alert.where(dismissed_at: nil))
        )
    end
  end
end
