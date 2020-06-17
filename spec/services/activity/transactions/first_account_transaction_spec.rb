require 'rails_helper'

RSpec.describe Activity::Transactions::FirstAccountTransaction do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end

  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'first_account_transaction',
      meta: { account_id: account.id, id: 123 }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe 'contants' do
    it 'has the correct value for EVENT' do
      expect(
        Activity::Transactions::FirstAccountTransaction::EVENT
      ).to eq 'first_account_transaction'
    end
  end

  describe '#process' do
    it 'creates a push notification to the user and the partner' do
      creator =
        PushNotifications::Creator.new(
          user: user, title: '', body: '', event: ''
        )
      expect(creator).to receive(:create)
      expect(PushNotifications::Creator).to receive(:new).with(
        user: user,
        title: 'Yay',
        body: 'You spent money',
        event: Activity::Transactions::FirstAccountTransaction::EVENT,
        meta: {
          'account_id' => account.id, 'id' => 123, grouping: 'transaction'
        }
      ).and_return creator
      expect(subject).to receive(:notify_partner)
      subject.process
    end
  end

  describe '#notify_partner' do
    it 'creates a push notification to the partner' do
      creator =
        PushNotifications::Creator.new(
          user: partner, title: '', body: '', event: ''
        )
      expect(creator).to receive(:create)
      expect(PushNotifications::Creator).to receive(:new).with(
        user: partner,
        title: 'Yay',
        body: 'You spent money',
        event: Activity::Transactions::FirstAccountTransaction::EVENT,
        meta: {
          'account_id' => account.id, 'id' => 123, grouping: 'transaction'
        }
      ).and_return creator
      subject.notify_partner
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
