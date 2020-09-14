require 'rails_helper'

RSpec.describe Activity::Transactions::FirstAccountTransaction do
  let(:account) { create(:account) }
  let(:tx) { create(:tran, account: account, amount_in_cents: -10_000) }
  let!(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end

  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'first_account_transaction',
      meta: { transaction_id: tx.id, id: 123 }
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
    it 'creates an alert to the user and the partner' do
      Timecop.freeze do
        expect(Alert).to receive(:create).with(
          user: user,
          title: 'Yay! You spent some money!',
          event: Activity::Transactions::FirstAccountTransaction::EVENT,
          meta: {
            'transaction_id' => tx.id, 'id' => 123, grouping: 'transaction'
          },
          expires_at: 10.days.from_now
        )
        expect(subject).to receive(:notify_partner)
        subject.process
      end
    end
  end

  describe '#notify_partner' do
    it 'creates a push notification to the partner' do
      Timecop.freeze do
        expect(Alert).to receive(:create).with(
          user: partner,
          title: 'Yay! You spent some money!',
          event: Activity::Transactions::FirstAccountTransaction::EVENT,
          meta: {
            'transaction_id' => tx.id, 'id' => 123, grouping: 'transaction'
          },
          expires_at: 10.days.from_now
        )
        subject.notify_partner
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
