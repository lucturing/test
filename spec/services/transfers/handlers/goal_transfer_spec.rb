require 'rails_helper'

RSpec.describe Transfers::Handlers::GoalTransfer do
  let(:user) { create(:user) }
  let(:source) { create(:goal, creator: user, user_ids: [user.id]) }
  let(:target) { create(:goal, creator: user, user_ids: [user.id]) }
  let(:xfer) do
    create(:network_transfer, source: source, target: target, initiator: user)
  end
  let(:subject) { described_class.new(network_transfer: xfer) }

  describe 'initialize' do
    it 'expects a network transfer argument' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#process' do
    it 'stops execution if the source balance is less than the amount' do
      expect { subject.process }.to raise_error InsufficientGoalFundsError
    end

    context 'with a valid source' do
      let!(:source_starting_ledger_item) do
        source.goal_ledger_items.create(
          credit_amount_in_cents: 50_000,
          ending_balance_in_cents: 50_000,
          source: source
        )
      end

      it 'stops execution and raises if the goals arent transferrable between them' do
        target.update!(user_ids: [123])
        expect { subject.process }.to raise_error FailedTransferError
      end

      it 'stops execution and raises if the source cant be debited' do
        expect(subject).to receive(:debit_source_goal).and_return GoalLedgerItem
                                                 .new # unpersisted
        ledger_count = GoalLedgerItem.count
        expect { subject.process }.to raise_error FailedTransferError
        expect(GoalLedgerItem.count).to eq ledger_count
      end

      it 'stops execution and raises an error if the target cant be credited' do
        expect(subject).to receive(
          :credit_target_goal
        ).and_return GoalLedgerItem.new # unpersisted
        ledger_count = GoalLedgerItem.count
        expect { subject.process }.to raise_error FailedTransferError
        expect(GoalLedgerItem.count).to eq ledger_count
      end

      it 'creates the credit and debit ledger items expected' do
        expect(source.reload.balance_in_cents).to eq 50_000
        expect(target.reload.balance_in_cents).to eq 0
        expect { subject.process }.to change(GoalLedgerItem, :count).by(2)
        expect(source.reload.balance_in_cents).to eq 40_000
        expect(target.reload.balance_in_cents).to eq 10_000
      end

      it "updates the transfer's status" do
        expect(xfer.status).to eq 'pending'
        subject.process
        expect(xfer.reload.status).to eq 'posted'
      end
    end
  end
end
