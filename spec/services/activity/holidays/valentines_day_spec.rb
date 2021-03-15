require 'rails_helper'

RSpec.describe Activity::Holidays::ValentinesDay do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:event) do
    ActivityEvent.new(
      user: user, event: Activity::Holidays::ValentinesDay::EVENT
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe 'contants' do
    it 'has the correct value for EVENT' do
      expect(
        Activity::Holidays::ValentinesDay::EVENT
      ).to eq 'holiday_valentines_day'
    end
  end

  describe '#process' do
    it 'creates a push notification to the user' do
      creator =
        PushNotifications::Creator.new(
          user: user, title: '', body: '', event: ''
        )
      expect(creator).to receive(:create)
      expect(PushNotifications::Creator).to receive(:new).with(
        user: user,
        title: "Happy Valentine's Day",
        body: 'Send your partner some love. Tap to send a love note.',
        event: Activity::Holidays::ValentinesDay::EVENT,
        meta: { alert_id: a_kind_of(Integer) }
      ).and_return creator
      subject.process
    end

    it 'creates an alert' do
      user.alerts.destroy_all
      expect(user.alerts.count).to eq 0
      expect { subject.process }.to change(Alert, :count).by(1)
      alert = user.reload.alerts.last
      expect(alert.title).to eq "Happy Valentine's Day"
      expect(
        alert.subtitle
      ).to eq 'Send your partner some love. Tap to send a love note.'
      expect(alert.expires_at).to_not eq nil
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
