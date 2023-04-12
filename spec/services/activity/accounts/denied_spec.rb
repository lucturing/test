require 'rails_helper'

RSpec.describe Activity::Accounts::Denied do
  let!(:user) { create(:user) }
  let(:tp_id) { 'apn_123' }
  let!(:pa) { create(:person_application, user: user, external_id: tp_id) }
  let(:event_missing_app) do
    ActivityEvent.new(user: user, event: Activity::Accounts::Denied::EVENT)
  end
  let(:account_app) do
    create(:account_application).tap do |obj|
      obj.update(person_applications: [pa])
    end
  end
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: Activity::Accounts::Denied::EVENT,
      meta: {
        id: account_app.id
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    it 'sends the normal rejected mailer if theres no found account app' do
      mailer = AccountApplicationMailer.rejected_joint(user)
      expect(mailer).to receive(:deliver)
      expect(AccountApplicationMailer).to receive(:rejected_joint).with(
        user
      ).and_return mailer
      described_class.new(activity_event: event_missing_app).process
    end

    it 'creates an analytics event for the user' do
      subject.process
      expect(user.analytics_events.count).to eq 1
      evt = user.analytics_events.last
      expect(evt.name).to eq 'application-submitted'
      expect(evt.data).to eq({ 'response' => 'fail' })
      expect(evt.source).to eq 'ruby'
      expect(evt.target).to eq 'mixpanel'
    end

    context 'personal account' do
      let(:account_app) do
        create(:account_application, account_type: 'individual').tap do |obj|
          obj.update(person_applications: [pa])
        end
      end

      it 'sends the right mailer' do
        mailer = AccountApplicationMailer.rejected_individual(user: user)
        expect(mailer).to receive(:deliver)
        expect(AccountApplicationMailer).to receive(:rejected_individual).with(
          user: user
        ).and_return mailer
        described_class.new(activity_event: event).process
      end
    end

    context 'joint account' do
      let(:account_app) do
        create(:account_application, :joint).tap do |obj|
          obj.update(person_applications: [pa])
        end
      end

      it 'sends the right mailer' do
        mailer = AccountApplicationMailer.rejected_joint(user)
        expect(mailer).to receive(:deliver)
        expect(AccountApplicationMailer).to receive(:rejected_joint).with(
          user
        ).and_return mailer
        described_class.new(activity_event: event).process
      end
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
