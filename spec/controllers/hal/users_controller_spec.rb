require 'rails_helper'

RSpec.describe Hal::UsersController, type: :controller do
  describe 'GET #voicemail_received' do
    let(:params) do
      {
        'RecordingSource' => 'RecordVerb',
        'RecordingSid' => SecureRandom.hex,
        'RecordingUrl' => 'https://this-would-be-twilio.com/recording_url',
        'RecordingStatus' => 'completed',
        'RecordingChannels' => '1',
        'ErrorCode' => '0',
        'CallSid' => SecureRandom.hex,
        'RecordingStartTime' => Time.current.iso8601,
        'AccountSid' => SecureRandom.hex,
        'RecordingDuration' => '3'
      }
    end

    before do
      mock_basic_auth(ENV['IVR_UN'], ENV['IVR_PW'])

      allow(ENV).to receive(:fetch) do |key, default|
        key == 'SERVER_ENV' ? 'production' : default
      end
    end

    it 'returns the expected response' do
      get :voicemail_received, params: params

      expect(response.status).to eq 200
      expect(response.body).to eq({ ok: true }.to_json)
    end

    it 'records a webhook record' do
      expect { get :voicemail_received, params: params }.to change(
        WebhookRecord,
        :count
      ).by(1)

      expect(WebhookRecord.last).to have_attributes(
        params:
          params.merge(
            'action' => 'voicemail_received',
            'controller' => 'hal/users'
          ),
        source: 'twilio.voicemail_received'
      )
    end

    it 'sends a slack notification' do
      expect(SlackNotifier).to receive(:send).with(
        'New voicemail received',
        blocks: [
          {
            text: {
              text: 'New voicemail received',
              type: 'plain_text'
            },
            type: 'header'
          },
          {
            text: {
              text:
                '<https://this-would-be-twilio.com/recording_url|🎧: Recording (3s)>',
              type: 'mrkdwn'
            },
            type: 'section'
          },
          {
            elements: [
              {
                text:
                  "Recorded at: #{Time.parse(params['RecordingStartTime']).in_time_zone('America/New_York').strftime('%b %d %Y at %H:%M %Z')}",
                type: 'plain_text'
              }
            ],
            type: 'context'
          }
        ],
        eng: false
      )

      get :voicemail_received, params: params
    end

    it 'sends a pagerduty alert' do
      expect(Canary::Escalations::Cx).to receive(:notify).with(
        summary: 'New voicemail received',
        data:
          params.merge(
            'action' => 'voicemail_received',
            'controller' => 'hal/users'
          )
      )

      get :voicemail_received, params: params
    end
  end
end
