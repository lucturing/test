require 'rails_helper'

RSpec.describe CheckDeposits::Disburser do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:goal) do
    create(:goal, account:, creator: user, user_ids: account.user_ids)
  end
  let!(:check_deposit) do
    create(
      :check_deposit,
      to: goal,
      creator: user,
      amount_in_cents: 1234,
      memo: 'hi',
      submitted_at: Time.current,
      account:
    )
  end

  let(:tx) do
    create(:tran, amount_in_cents: 1234, check_deposit_id: check_deposit.id)
  end

  let(:pd) do
    PendingDisbursement.create(
      target: goal,
      tran: tx,
      amount_in_cents: 1234,
      source: check_deposit,
      process_on: check_deposit.completion_estimate
    )
  end
  let(:subject) { described_class.new(tx:) }

  describe '#new' do
    it 'requires a tx' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#process' do
    let(:completion_estimate) { 3.days.from_now }
    before do
      check_deposit.update(completion_estimate:)
      allow(subject.check_deposit).to receive(
        :update_completion_estimate
      ).and_return true
    end

    it 'ensures that the transaction appeared at timestamp is set on the check_deposit' do
      expect(check_deposit.transaction_appeared_at).to eq nil
      subject.process
      expect(check_deposit.reload.transaction_appeared_at).to eq tx.created_at
    end
  end
end
