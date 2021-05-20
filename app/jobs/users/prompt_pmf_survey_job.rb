module Users
  class PromptPmfSurveyJob < ActiveJob::Base
    queue_as :low

    attr_reader :user, :alert

    def perform(user_id:, alert_id:)
      @alert = Alert.find_by(id: alert_id)
      @user = User.find_by(id: user_id)

      return if user.blank? || alert.blank? || alert_inactive?
      return if pmf_survey.took_survey_recently?

      if user.push_tokens.present?
        title = alerted_before? ? 'Are we official? 🧑‍🤝‍🧑' : '🙋‍♂️ Quick question'
        body =
          if alerted_before?
            'Can you answer 4 quick questions about Zeta?'
          else
            'Can you help us make Zeta better?'
          end

        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: body,
          event: alert.event,
          meta: alert.meta.merge(alert_id: alert.id)
        ).create
      end
    end

    def pmf_survey
      @pmf_survey ||= Surveys::ProductMarketFit.new(user: user)
    end

    def alerted_before?
      alert.meta.fetch('alert_count', 0) > 0
    end

    def alert_inactive?
      alert&.status != 'active'
    end
  end
end
