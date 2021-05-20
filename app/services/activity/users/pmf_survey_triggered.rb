module Activity
  module Users
    class PmfSurveyTriggered < Activity::Base
      EVENT = 'pmf_survey_triggered'

      def process
        title = alerted_before? ? 'Are we official? 🧑‍🤝‍🧑' : '🙋‍♂️ Quick question'
        body =
          if alerted_before?
            'Are we officially your couples bank? Answer 4 quick questions to let us know.'
          else
            'We want to make Zeta better. Please answer 4 quick questions to let us know.'
          end

        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: body,
            event: EVENT,
            meta: meta.merge(alert_count: pmf_survey.prior_alert_count),
            expires_at: 7.days.from_now
          )

        ::Users::PromptPmfSurveyJob.set(wait: 5.days).perform_later(
          user_id: user.id, alert_id: alert.id
        )
      end

      def process_async
        process
      end

      def pmf_survey
        @pmf_survey ||= Surveys::ProductMarketFit.new(user: user)
      end

      def alerted_before?
        @alerted_before ||= pmf_survey.prior_alert_count > 0
      end
    end
  end
end
