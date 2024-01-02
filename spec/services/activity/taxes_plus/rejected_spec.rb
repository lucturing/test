require 'rails_helper'

RSpec.describe Activity::TaxesPlus::Rejected do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:event) do
    ActivityEvent.new(user: user, event: Activity::TaxesPlus::Rejected::EVENT)
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe 'contants' do
    it 'has the correct value for EVENT' do
      expect(Activity::TaxesPlus::Rejected::EVENT).to eq 'taxes_plus_rejected'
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
        title: '🪓 Tax return rejected',
        body:
          'Your return has been rejected by the IRS and needs your attention. Tap for details.',
        event: 'taxes_plus_rejected',
        meta: {
          grouping: 'taxes_plus',
          id: nil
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
