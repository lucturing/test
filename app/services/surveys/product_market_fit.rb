module Surveys
  class ProductMarketFit
    FUNDING_THRESHOLD = 60
    RETAKE_THRESHOLD = 60
    OLD_HAT_RETAKE_THRESHOLD = 365

    def initialize(user:)
      @user = user
    end

    def show_survey?
      return false unless meets_funding_threshold?
      alert_exists = recent_alerts.exists?
      create_alert unless alert_exists
      return false if took_survey_recently? || alert_exists
      true
    end

    def prior_alert_count
      prior_alerts.count
    end

    def took_survey_recently?
      recent_survey_responses.exists?
    end

    private

    attr_reader :user

    def meets_funding_threshold?
      user.accounts.where('initially_funded_at < ?', funding_threshold).exists?
    end

    def recent_alerts
      prior_alerts.where('updated_at >= ?', retake_threshold)
    end

    def prior_alerts
      @prior_alerts ||=
        Alert.where(
          user: user,
          event: Activity::Users::PmfSurveyTriggered::EVENT
        )
    end

    def create_alert
      ActivityEvent.create(
        user: user,
        event: Activity::Users::PmfSurveyTriggered::EVENT
      )
    end

    def recent_survey_responses
      survey_responses.where('updated_at >= ?', retake_threshold)
    end

    def survey_responses
      @survey_responses ||= user.survey_responses
    end

    def funding_threshold
      @funding_threshold ||= DateTime.current - FUNDING_THRESHOLD.days
    end

    def retake_threshold
      @retake_threshold ||=
        DateTime.current -
          (prior_alert_count > 1 ? OLD_HAT_RETAKE_THRESHOLD : RETAKE_THRESHOLD)
            .days
    end
  end
end
