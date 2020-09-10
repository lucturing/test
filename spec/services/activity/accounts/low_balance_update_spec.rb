require 'rails_helper'

RSpec.describe Activity::Accounts::LowBalanceUpdate do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'low_balance_update',
      meta: { account_id: account.id, balance: -120 }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe 'contants' do
    it 'has the correct value for EVENT' do
      expect(
        Activity::Accounts::LowBalanceUpdate::EVENT
      ).to eq 'low_balance_update'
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
        title: 'Low balance',
        body:
          'Your balance is -$1.20. Tap to send money to your Zeta account 🧾',
        event: Activity::Accounts::LowBalanceUpdate::EVENT,
        meta: {
          'account_id' => account.id, 'balance' => -120, grouping: 'move_money'
        },
        no_rollup: true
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
