module Activity
  module Users
    class PmfSurveyTriggered < Activity::Base
      EVENT = 'pmf_survey_triggered'

      def process
        message =
          'We want to make Zeta better. Answer 4 quick questions to let us know.'
        alert =
          Alert.create(
            user: user,
            title: 'Quick question.',
            subtitle: message,
            event: EVENT,
            meta: meta,
            expires_at: 7.days.from_now
          )
      end

      def process_async
        process
      end
    end
  end
end
