require 'rails_helper'

RSpec.describe Activity::Accounts::LowBillReserveUpdate do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'balance_update',
      meta: { id: account.id, balance: 120 }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  before { user.update(pfm_user: create(:pfm_user, first_name: 'Dave')) }

  describe 'contants' do
    it 'has the correct value for EVENT' do
      expect(
        Activity::Accounts::LowBillReserveUpdate::EVENT
      ).to eq 'low_bill_reserve_update'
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
        title: 'Top up your bill reserve.',
        body:
          'Your bill reserve is below the target, tap to send money to your Zeta account. 🧾',
        event: Activity::Accounts::LowBillReserveUpdate::EVENT,
        meta: { 'id' => account.id, 'balance' => 120, grouping: 'move_money' },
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
