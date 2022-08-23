require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Users::PmfSurveyTriggered do
  include ActiveJob::TestHelper

  let(:user_team) { create(:team) }
  let(:account) { create(:account, team: user_team) }
  let(:user) { account.users.first }

  let(:event) { ActivityEvent.new(user: user, event: 'pmf_survey_triggered') }
  let(:subject) { described_class.new(activity_event: event) }

  let(:title) { '🙋‍♂️ Quick question' }
  let(:body) do
    'We want to make Zeta better. Please answer 4 quick questions to let us know.'
  end

  it_behaves_like 'an activity that creates an alert' do
    let(:expires_at) { 7.days.from_now }
    let(:meta) { { alert_count: 0 } }
  end

  it 'enqueues a push notification job for 5 days in the future' do
    ActiveJob::Base.queue_adapter = :test
    expect { subject.process }.to have_enqueued_job(Users::PromptPmfSurveyJob)
      .with(user_id: user.id, alert_id: a_kind_of(Integer))
  end

  context 'user has been prompted to take the survey before' do
    let!(:prior_alert) do
      create(
        :alert,
        user: user,
        event: Activity::Users::PmfSurveyTriggered::EVENT
      )
    end

    it_behaves_like 'an activity that creates an alert' do
      let(:title) { 'Are we official? 🧑‍🤝‍🧑' }
      let(:body) do
        'Are we officially your couples bank? Answer 4 quick questions to let us know.'
      end
      let(:expires_at) { 7.days.from_now }
      let(:meta) { { alert_count: 1 } }
    end

    it 'enqueues a push notification job for 5 days in the future' do
      ActiveJob::Base.queue_adapter = :test
      expect { subject.process }.to have_enqueued_job(Users::PromptPmfSurveyJob)
        .with(user_id: user.id, alert_id: a_kind_of(Integer))
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
