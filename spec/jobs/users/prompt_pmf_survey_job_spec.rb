require 'rails_helper'

RSpec.describe Users::PromptPmfSurveyJob, type: :job do
  include ActiveJob::TestHelper
  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end

  let!(:user) { create :user }
  let!(:alert) do
    create :alert,
           user: user,
           event: Activity::Users::PmfSurveyTriggered::EVENT,
           meta: {
             alert_count: 0
           }
  end
  let!(:token) { create(:device_token, user: user) }

  context 'when user has taken survey recently' do
    let!(:prior_response) { create :survey_response, user: user }

    it 'does not create a push notification' do
      expect(PushNotifications::Creator).to_not receive(:new)
      expect do
        described_class.perform_now(user_id: user.id, alert_id: alert.id)
      end.to_not(change { PushEvent.count })
    end
  end

  context 'when alert is no longer active' do
    before { alert.action! }

    it 'does not create a push notification' do
      expect(PushNotifications::Creator).to_not receive(:new)
      expect do
        described_class.perform_now(user_id: user.id, alert_id: alert.id)
      end.to_not(change { PushEvent.count })
    end
  end

  context 'when user has not been prompted to take the survey before' do
    let(:push_creator) do
      instance_double('PushNotifications::Creator', create: nil)
    end

    it 'uses the correct copy' do
      expect(PushNotifications::Creator).to receive(:new)
        .with(
          title: '🙋‍♂️ Quick question',
          body: 'Can you help us make Zeta better?',
          user: user,
          event: Activity::Users::PmfSurveyTriggered::EVENT,
          meta: alert.meta.merge(alert_id: alert.id)
        )
        .and_return(push_creator)

      described_class.perform_now(user_id: user.id, alert_id: alert.id)
    end
  end

  context 'when user has been prompted to take the survey before' do
    let!(:alert) do
      create :alert,
             user: user,
             event: Activity::Users::PmfSurveyTriggered::EVENT,
             meta: {
               alert_count: 1
             }
    end

    let(:push_creator) do
      instance_double('PushNotifications::Creator', create: nil)
    end

    it 'uses the correct copy' do
      expect(PushNotifications::Creator).to receive(:new)
        .with(
          title: 'Are we official? 🧑‍🤝‍🧑',
          body: 'Can you answer 4 quick questions about Zeta?',
          user: user,
          event: Activity::Users::PmfSurveyTriggered::EVENT,
          meta: alert.meta.merge(alert_id: alert.id)
        )
        .and_return(push_creator)

      described_class.perform_now(user_id: user.id, alert_id: alert.id)
    end
  end
end
