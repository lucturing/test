require 'rails_helper'

RSpec.describe Goals::Adjuster do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:counterparty) { create(:counterparty, creator: user) }
  let(:goal) { create(:goal, user_ids: account.user_ids, creator: user) }
  let(:xfer) do
    create(
      :transfer,
      from: goal, to: counterparty, amount_in_cents: 12_345, creator: user
    )
  end
  let(:tx) do
    create(
      :tran,
      account_id: account.id,
      amount_in_cents: -12_345,
      goal: goal,
      transfer: xfer
    )
  end
  let(:subject) { described_class.new(tx: tx) }

  describe '#new' do
    it 'expects a transaction' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end

    it 'locates the affected goal' do
      expect(subject.goal).to eq goal
    end
  end

  describe '#can_adjust_goal?' do
    it 'returns true if the account owners match the goal owners' do
      expect(subject.can_adjust_goal?).to eq true
    end

    it 'returns false if the account owners dont match the goal owners' do
      goal.update(user_ids: [user.id])
      expect(subject.can_adjust_goal?).to eq false
    end
  end

  describe '#already_adjusted?' do
    it 'returns false if theres no existing ledger adjustment' do
      expect(subject.already_adjusted?).to eq false
    end

    it 'returns true if theres an existing ledger adjustment for the transaction' do
      goal.goal_ledger_items.create(
        source: tx, debit_amount_in_cents: 12_345, ending_balance_in_cents: 0
      )
      expect(subject.already_adjusted?).to eq true
    end
  end

  describe '#direction' do
    it 'returns credit if the original transfer is a credit' do
      xfer.update(from: counterparty, to: goal)
      expect(subject.direction).to eq 'credit'
    end

    it 'returns debit if the original transfer is a debit' do
      expect(subject.direction).to eq 'debit'
    end

    it 'returns nil if the original is an account' do
      xfer.update(from: account)
      expect(subject.direction).to eq nil
    end
  end

  describe '#process' do
    it 'doesnt adjust the goal if the tx doesnt have a goal' do
      tx.update(goal_id: nil)
      expect { subject.process }.to_not change(GoalLedgerItem, :count)
    end

    it 'doesnt adjust the goal if the tx cant adjust the goal' do
      expect(subject).to receive(:can_adjust_goal?).and_return false
      expect { subject.process }.to_not change(GoalLedgerItem, :count)
    end

    it 'doesnt adjust the goal if the goal is already adjusted by this tx' do
      goal.goal_ledger_items.create(
        source: tx, debit_amount_in_cents: 12_345, ending_balance_in_cents: 0
      )
      expect { subject.process }.to_not change(GoalLedgerItem, :count)
    end

    it 'doesnt adjust the goal if there is no direction' do
      expect(subject).to receive(:direction).and_return nil
      expect { subject.process }.to_not change(GoalLedgerItem, :count)
    end

    context 'for a credit transfer' do
      let(:xfer) do
        create(
          :transfer,
          from: counterparty, to: goal, amount_in_cents: 12_345, creator: user
        )
      end
      let(:tx) do
        create(
          :tran,
          account_id: account.id,
          amount_in_cents: 12_345,
          goal: goal,
          transfer: xfer
        )
      end

      it 'creates the expected ledger item' do
        expect(goal.goal_ledger_items.count).to eq 0
        expect { subject.process }.to change(GoalLedgerItem, :count).by(1)
        li = goal.reload.goal_ledger_items.last
        expect(li.source).to eq tx
        expect(li.credit_amount_in_cents).to eq 12_345
        expect(li.debit_amount_in_cents).to eq 0
        expect(li.ending_balance_in_cents).to eq 12_345
      end
    end

    context 'for a debit transfer' do
      let(:xfer) do
        create(
          :transfer,
          from: goal, to: counterparty, amount_in_cents: 12_345, creator: user
        )
      end
      let(:tx) do
        create(
          :tran,
          account_id: account.id,
          amount_in_cents: -12_345,
          goal: goal,
          transfer: xfer
        )
      end

      it 'creates the expected ledger item' do
        expect(goal.goal_ledger_items.count).to eq 0
        expect { subject.process }.to change(GoalLedgerItem, :count).by(1)
        li = goal.reload.goal_ledger_items.last
        expect(li.source).to eq tx
        expect(li.credit_amount_in_cents).to eq 0
        expect(li.debit_amount_in_cents).to eq 12_345
        expect(li.ending_balance_in_cents).to eq -12_345
      end
    end
  end
end
