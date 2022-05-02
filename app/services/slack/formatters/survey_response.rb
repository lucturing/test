module Slack
  module Formatters
    class SurveyResponse
      attr_reader :survey_response
      def initialize(survey_response)
        @survey_response = survey_response
      end

      def to_slack_output
        {
          'blocks': [
            {
              'type': 'header',
              'text': {
                'type': 'plain_text',
                'text': 'New Survey Response'
              }
            },
            { 'type': 'section', 'fields': fields },
            {
              'type': 'section',
              'text': {
                'type': 'mrkdwn',
                'text': 'You can follow up with this user in Jarvis.'
              },
              'accessory': {
                'type': 'button',
                'text': {
                  'type': 'plain_text',
                  'text': ':bust_in_silhouette: User Profile'
                },
                'value': 'user profile',
                'url': 'https://jarvis.askzeta.com/users/show?id=26669',
                'action_id': 'button-action'
              }
            },
            {
              'type': 'context',
              'elements': [
                {
                  'type': 'plain_text',
                  'text': 'Submitted at: 10/10/22 4:03 PM EST'
                }
              ]
            }
          ]
        }
      end

      private

      def fields
        [
          {
            'type': 'mrkdwn',
            'text': '*How sad would u be if u not zeta no more?*'
          },
          {
            'type': 'plain_text',
            'text':
              "There are many variations of passages of Lorem Ipsum available, but the majority have suffered alteration in some form, by injected humour, or randomised words which don't look even slightly believable. If you are going to use a passage of Lorem Ipsum, you need to be sure there isn't anything embarrassing hidden in the middle of text. All the Lorem Ipsum generators on the Internet tend to repeat predefined chunks as necessary, making this the first true generator on the Internet. It uses a dictionary of over 200 Latin words, combined with a handful of model sentence structures, to generate Lorem Ipsum which looks reasonable. The generated Lorem Ipsum is therefore always free from repetition, injected humour, or non-characteristic words etc.",
            'emoji': true
          }
        ]
      end
    end
  end
end
