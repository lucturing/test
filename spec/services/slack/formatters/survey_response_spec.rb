require 'rails_helper'

RSpec.describe Slack::Formatters::SurveyResponse do
  let(:response) { create :survey_response, :with_results }
  let(:user_id) { response.user_id }
  let(:jarvis_url) { ENV.fetch('JARVIS_URL', 'https://jarvis.askzeta.com') }
  subject { described_class.new(response) }

  describe '#to_slack_blocks_format' do
    it 'makes the JSON according to spec' do
      expect(subject.to_slack_blocks_format).to eq(
        [
          {
            type: 'header',
            text: {
              type: 'plain_text',
              text: 'New Survey Response'
            }
          },
          {
            type: 'section',
            fields: [
              {
                'type': 'mrkdwn',
                'text': "*#{response.results.first['prompt']}*"
              },
              {
                'type': 'plain_text',
                'text': response.results.first['answer'],
                'emoji': true
              },
              {
                'type': 'mrkdwn',
                'text': "*#{response.results.second['prompt']}*"
              },
              {
                'type': 'plain_text',
                'text': response.results.second['answer'],
                'emoji': true
              },
              {
                'type': 'mrkdwn',
                'text': "*#{response.results.third['prompt']}*"
              },
              {
                'type': 'plain_text',
                'text': response.results.third['answer'],
                'emoji': true
              },
              {
                'type': 'mrkdwn',
                'text': "*#{response.results.fourth['prompt']}*"
              },
              {
                'type': 'plain_text',
                'text': response.results.fourth['answer'],
                'emoji': true
              }
            ]
          },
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
                  "Submitted: #{response.created_at.in_time_zone('America/New_York').strftime('%b %d %Y at %H:%M %Z')}"
              }
            ]
          }
        ]
      )
    end
  end
end
