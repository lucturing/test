module Slack
  module Formatters
    class SurveyResponse
      attr_reader :survey_response
      delegate :user_id, to: :survey_response

      def initialize(survey_response)
        @survey_response = survey_response
      end

      def to_slack_blocks_format
        [
          {
            type: 'header',
            text: {
              type: 'plain_text',
              text: 'New Survey Response'
            }
          },
          { type: 'section', fields: fields },
          {
            type: 'section',
            text: {
              type: 'mrkdwn',
              text:
                "<#{jarvis_url}/users/show?id=#{user_id}|:bust_in_silhouette: Go to User Profile>"
            }
          },
          {
            type: 'context',
            elements: [
              {
                type: 'plain_text',
                text:
                  "Submitted: #{survey_response.created_at.in_time_zone('America/New_York').strftime('%b %d %Y at %H:%M %Z')}"
              }
            ]
          }
        ]
      end

      private

      def jarvis_url
        ENV.fetch('JARVIS_URL', 'https://jarvis.askzeta.com')
      end

      def fields
        survey_response.results.flat_map do |q|
          [
            { 'type': 'mrkdwn', 'text': "*#{q['prompt']}*" },
            {
              'type': 'plain_text',
              'text': q['answer'] || '_No response_',
              'emoji': true
            }
          ]
        end
      end
    end
  end
end
