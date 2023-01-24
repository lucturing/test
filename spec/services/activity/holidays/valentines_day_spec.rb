require 'rails_helper'

RSpec.describe Activity::Holidays::ValentinesDay do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: Activity::Holidays::ValentinesDay::EVENT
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
          user: user,
          title: '',
          body: '',
          event: ''
        )
      expect(creator).to receive(:create)
      expect(PushNotifications::Creator).to receive(:new).with(
        user: user,
        title: 'Happy Valentines Day ❤️',
        body: "Send #{account.users.last.first_name} some love.",
        event: Activity::Holidays::ValentinesDay::EVENT,
        priority: 'high'
      ).and_return creator
      subject.process
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
