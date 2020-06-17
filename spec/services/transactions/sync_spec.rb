require 'rails_helper'

RSpec.describe Transactions::Sync do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let!(:partner) { account.users.last }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end
  let!(:card) { create(:card, account: account, status: 'active') }

  let(:subject) { described_class.new(account: account) }

  before do
    user.update(push_new_charges: true)
    partner.update(push_new_charges: true)
  end

  describe '#new' do
    it 'requires an account arg' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end

    it 'stores references to associated objects for memoized access' do
      expect(subject.transactions).to eq []
    end
  end

  describe '#process' do
    it 'asks the api client for transactions in the range provided' do
      Timecop.freeze do
        expect(subject.api_client).to receive(:retrieve).with(
          from: 1.day.ago, to: 1.day.from_now
        ).and_return []
        subject.process(from: 1.day.ago, to: 1.day.from_now)
      end
    end

    it 'defaults the to arg as todays date' do
      Timecop.freeze do
        expect(subject.api_client).to receive(:retrieve).with(
          from: 1.day.ago, to: Time.now.utc
        ).and_return []
        subject.process(from: 1.day.ago)
      end
    end

    it 'calls to update the account timestamps' do
      allow(subject.api_client).to receive(:retrieve).and_return []
      expect(subject).to receive(:update_account_timestamps)
      subject.process(from: 1.day.ago)
    end

    it 'calls to notify users' do
      allow(subject.api_client).to receive(:retrieve).and_return []
      expect(subject).to receive(:notify_users)
      subject.process(from: 1.day.ago)
    end

    pending
    it 'calls the upserter with the provided data and records the transaction locally' do
    end
  end

  describe '#notify_users' do
    let(:t1) { create(:tran, account: account) }
    let(:t2) { create(:tran, account: account) }

    it 'creates an activity event for each transaction if the user is enrolled in pushes' do
      partner.update(push_new_charges: false)
      subject.transactions = [t1, t2]
      expect { subject.notify_users }.to change(ActivityEvent, :count).by(2)
      expect(subject.activity_events.map(&:event).uniq).to eq %w[
           new_transaction
         ]
      expect(subject.activity_events.map(&:user).uniq).to eq [user]
      expect(subject.activity_events.map(&:meta).uniq).to match_array(
        [{ 'id' => t1.id, 'owner' => 'me' }, { 'id' => t2.id, 'owner' => 'me' }]
      )
    end

    it 'creates an activity event for each transaction if the partner is enrolled in pushes' do
      user.update(push_new_charges: false)
      subject.transactions = [t1, t2]
      expect { subject.notify_users }.to change(ActivityEvent, :count).by(2)
      expect(subject.activity_events.map(&:event).uniq).to eq %w[
           new_transaction
         ]
      expect(subject.activity_events.map(&:user).uniq).to eq [partner]
      expect(subject.activity_events.map(&:meta).uniq).to match_array(
        [{ 'id' => t1.id, 'owner' => 'me' }, { 'id' => t2.id, 'owner' => 'me' }]
      )
    end
  end

  describe '#update_account_timestamps' do
    let(:t1) { create(:tran, account: account, occurred_at: 1.day.ago) }
    let(:t2) { create(:tran, account: account, occurred_at: Time.now.utc) }

    it 'updates the last transaction date to the last date of the transactions created' do
      subject.transactions = [t1, t2]
      expect(card.last_transaction_at).to eq nil
      subject.update_account_timestamps
      expect(card.reload.last_transaction_at).to eq t2.occurred_at
    end

    it 'doesnt update the last transaction date if there were no transactions' do
      subject.transactions = []
      expect(card.last_transaction_at).to eq nil
      subject.update_account_timestamps
      expect(card.reload.last_transaction_at).to eq nil
    end

    it 'triggers the account to mark its first transaction if not set' do
      subject.transactions = [t1, t2]
      expect(subject.account.first_transaction_at).to eq nil
      expect(subject.account).to receive(:mark_first_transaction).with(
        transaction: t1
      )
      subject.update_account_timestamps
    end

    it 'doesnt trigger the account to mark its first if its been set' do
      subject.transactions = [t1, t2]
      account.update(first_transaction_at: 1.day.ago)
      expect(account).to_not receive(:mark_first_transaction)
      subject.update_account_timestamps
    end
  end

  describe '#api_client' do
    it 'initializes and memoizes the galileo service object' do
      expect(Treasury::Transaction).to receive(:new).with(account: account)
        .and_call_original
      subject.api_client
      expect(Treasury::Transaction).to_not receive(:new)
      subject.api_client
    end
  end
end
