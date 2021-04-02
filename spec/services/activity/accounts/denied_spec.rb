require 'rails_helper'

RSpec.describe Activity::Accounts::Denied do
  let!(:user) { create(:user) }
  let(:event_missing_app) do
    ActivityEvent.new(user: user, event: Activity::Accounts::Denied::EVENT)
  end
  let(:account_app) { create(:account_application, user_ids: [user.id]) }
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: Activity::Accounts::Denied::EVENT,
      meta: { id: account_app.id }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    it 'sends the normal rejected mailer if theres no found account app' do
      mailer = AccountApplicationMailer.rejected(user)
      expect(mailer).to receive(:deliver)
      expect(AccountApplicationMailer).to receive(:rejected).with(
        user
      ).and_return mailer
      described_class.new(activity_event: event_missing_app).process
    end

    it 'sends the equifax rejected mailer if the account app reason is equifax' do
      account_app.update(
        kyc_status: {
          'kyc_person_status' => {
            "#{user.tp_id}" => {
              'reason': "#{Treasury::Apply::EQUIFAX_DECLINE}",
              'status': 'rejected'
            }
          }
        }
      )
      mailer = AccountApplicationMailer.equifax_rejected(user)
      expect(mailer).to receive(:deliver)
      expect(AccountApplicationMailer).to receive(:equifax_rejected).with(
        user
      ).and_return mailer
      subject.process
    end

    it 'sends the normal invalid id rejected mailer if the account app reason is other decline' do
      account_app.update(
        kyc_status: {
          'kyc_person_status' => {
            "#{user.tp_id}" => {
              'reason': "#{Treasury::Apply::OTHER_DECLINE}",
              'status': 'rejected'
            }
          }
        }
      )
      mailer = AccountApplicationMailer.invalid_id_rejected(user)
      expect(mailer).to receive(:deliver)
      expect(AccountApplicationMailer).to receive(:invalid_id_rejected).with(
        user
      ).and_return mailer
      subject.process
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
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
