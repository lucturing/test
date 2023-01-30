require 'rails_helper'

RSpec.describe Activity::TaxesPlus::Completed do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:event) do
    ActivityEvent.new(user: user, event: Activity::TaxesPlus::Completed::EVENT)
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe 'contants' do
    it 'has the correct value for EVENT' do
      expect(Activity::TaxesPlus::Completed::EVENT).to eq 'taxes_plus_completed'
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
        title: '📠 Tax return success!',
        body:
          'Your return has been accepted by the IRS and your account has been charged. Tap for details.',
        event: 'taxes_plus_completed',
        meta: {
          grouping: 'taxes_plus'
        }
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
