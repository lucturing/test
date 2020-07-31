require 'rails_helper'

RSpec.describe Transactions::Processor do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let!(:partner) { account.users.last }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end
  let!(:card) { create(:card, account: account, status: 'active') }
  let(:t1) { create(:tran, account: account) }
  let(:t2) { create(:tran, account: account) }

  let(:subject) do
    described_class.new(account: account, transactions: [t1, t2])
  end

  before do
    user.update(push_new_charges: true)
    partner.update(push_new_charges: true)
  end

  describe '#new' do
    it 'requires an account and transactions arg' do
      expect { described_class.new }.to raise_error ArgumentError
      expect {
        described_class.new(account: account)
      }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#process' do
    it 'calls to update the account timestamps' do
      expect(subject).to receive(:update_account_timestamps)
      subject.process
    end

    it 'calls to handle notifications' do
      expect(subject).to receive(:handle_notifications)
      subject.process
    end
  end

  describe '#handle_notifications' do
    it 'creates an activity event for each transaction if the user is enrolled in pushes' do
      partner.update(push_new_charges: false)
      expect { subject.handle_notifications }.to change(ActivityEvent, :count)
        .by(2)
      expect(subject.activity_events.map(&:event).uniq).to eq %w[
           new_transaction
         ]
      expect(subject.activity_events.map(&:user).uniq).to eq [user]
      expect(subject.activity_events.map(&:meta).uniq).to match_array(
        [{ 'id' => t1.id }, { 'id' => t2.id }]
      )
    end

    it 'creates an activity event for each transaction if the partner is enrolled in pushes' do
      user.update(push_new_charges: false)
      expect { subject.handle_notifications }.to change(ActivityEvent, :count)
        .by(2)
      expect(subject.activity_events.map(&:event).uniq).to eq %w[
           new_transaction
         ]
      expect(subject.activity_events.map(&:user).uniq).to eq [partner]
      expect(subject.activity_events.map(&:meta).uniq).to match_array(
        [{ 'id' => t1.id }, { 'id' => t2.id }]
      )
    end
  end

  describe '#update_account_timestamps' do
    let!(:t1) { create(:tran, account: account, occurred_at: 1.day.ago) }
    let!(:t2) { create(:tran, account: account, occurred_at: Time.now.utc) }

    it 'triggers the account to mark its first transaction if not set' do
      expect(subject.account.first_transaction_at).to eq nil
      expect(subject.account).to receive(:mark_first_transaction).with(
        transaction: t1
      )
      subject.update_account_timestamps
    end

    it 'doesnt trigger the account to mark its first if its been set' do
      account.update(first_transaction_at: 1.day.ago)
      expect(account).to_not receive(:mark_first_transaction)
      subject.update_account_timestamps
    end
  end
end
