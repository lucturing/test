require 'rails_helper'

RSpec.describe Transfers::Handlers::Book do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:goal) { create(:goal, creator: user, user_ids: account.user_ids) }
  let(:goal2) { create(:goal, creator: user, user_ids: account.user_ids) }

  let(:g_to_a) do
    create(
      :transfer,
      from: goal, to: account, creator: user, amount_in_cents: 10_000
    )
  end
  let(:a_to_g) do
    create(
      :transfer,
      from: account, to: goal, creator: user, amount_in_cents: 10_000
    )
  end

  let(:g_to_g) do
    create(
      :transfer,
      from: goal, to: goal2, creator: user, amount_in_cents: 10_000
    )
  end

  let(:subject) { described_class.new(transfer: g_to_a) }

  describe 'initialize' do
    it 'expects a transfer transfer argument' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#validate_transfer' do
    context 'a goal to account transfer' do
      before do
        goal.goal_ledger_items.create(
          credit_amount_in_cents: 50_000,
          ending_balance_in_cents: 50_000,
          source: user
        )
      end

      it 'doesnt raise an error if the goal has sufficient funds and is eligible to transfer to the target' do
        expect { subject.validate_transfer }.to_not raise_error
      end

      it 'raises an error if the goal has insufficient funds' do
        goal.goal_ledger_items.last.destroy
        expect { subject.validate_transfer }.to raise_error(
          InsufficientGoalFundsError,
          "Balance of Goal #{goal.id} must be greater than or equal to 100.00"
        )
      end

      it 'raises an error if the goal cant transfer to the account' do
        expect(goal).to receive(:can_transfer_to?).with(
          account
        ).and_return false
        expect { subject.validate_transfer }.to raise_error(
          FailedTransferError,
          "Goal #{goal.id} and Account #{account.id} cannot transfer"
        )
      end
    end

    context 'a goal to goal transfer' do
      let(:subject) { described_class.new(transfer: g_to_g) }
      before do
        goal.goal_ledger_items.create(
          credit_amount_in_cents: 50_000,
          ending_balance_in_cents: 50_000,
          source: user
        )
      end

      it 'doesnt raise an error if the goal has sufficient funds and is eligible to transfer to the target' do
        expect { subject.validate_transfer }.to_not raise_error
      end

      it 'raises an error if the goal has insufficient funds' do
        goal.goal_ledger_items.last.destroy
        expect { subject.validate_transfer }.to raise_error(
          InsufficientGoalFundsError,
          "Balance of Goal #{goal.id} must be greater than or equal to 100.00"
        )
      end

      it 'raises an error if the goal cant transfer to the target goal' do
        expect(goal).to receive(:can_transfer_to?).with(goal2).and_return false
        expect { subject.validate_transfer }.to raise_error(
          FailedTransferError,
          "Goal #{goal.id} and Goal #{goal2.id} cannot transfer"
        )
      end
    end

    context 'an account to goal transfer' do
      let(:subject) { described_class.new(transfer: a_to_g) }

      it 'raises an error if the account has insufficient checking funds' do
        expect(account).to receive(:available_balance).and_return 0
        expect { subject.validate_transfer }.to raise_error(
          InsufficientGoalFundsError,
          "Balance of Account #{
            account.id
          } must be greater than or equal to 100.00"
        )
      end

      it 'doesnt raise an error if the account has enough checking funds and is eligible to transfer to the target' do
        expect_any_instance_of(Accounts::Balance).to receive(
          :fetch
        ).and_return OpenStruct.new(
                                     current_balance: 200_000,
                                     available_balance: 200_000
                                   )
        expect { subject.validate_transfer }.to_not raise_error
      end

      it 'raises an error if the account cant transfer to the goal' do
        expect_any_instance_of(Accounts::Balance).to receive(
          :fetch
        ).and_return OpenStruct.new(
                                     current_balance: 200_000,
                                     available_balance: 200_000
                                   )
        expect(account).to receive(:can_transfer_to?).with(
          goal
        ).and_return false
        expect { subject.validate_transfer }.to raise_error(
          FailedTransferError,
          "Account #{account.id} and Goal #{goal.id} cannot transfer"
        )
      end
    end
  end

  describe '#process' do
    context 'an account to a goal transfer' do
      let(:subject) { described_class.new(transfer: a_to_g) }

      before do
        allow_any_instance_of(Accounts::Balance).to receive(
          :fetch
        ).and_return OpenStruct.new(
                                     current_balance: 200_000,
                                     available_balance: 200_000
                                   )
      end

      it 'validates the transfer' do
        expect(subject).to receive(:validate_transfer)
        subject.process
      end

      it 'credits the amount expected to the goal' do
        expect(goal.balance_in_cents).to eq 0
        expect { subject.process }.to change(GoalLedgerItem, :count).by(1)
        expect(goal.reload.balance_in_cents).to eq 10_000
      end

      it 'updates the transfer status to sent' do
        subject.process
        expect(a_to_g.reload.status).to eq 'sent'
      end
    end

    context 'a goal to an account transfer' do
      let(:subject) { described_class.new(transfer: g_to_a) }
      before do
        goal.goal_ledger_items.create(
          credit_amount_in_cents: 50_000,
          ending_balance_in_cents: 50_000,
          source: user
        )
      end

      it 'validates the transfer' do
        expect(subject).to receive(:validate_transfer)
        subject.process
      end

      it 'debits the expected amount from the goal' do
        expect(goal.balance_in_cents).to eq 50_000
        expect { subject.process }.to change(GoalLedgerItem, :count).by(1)
        expect(goal.reload.balance_in_cents).to eq 40_000
      end
    end

    context 'a goal to a goal transfer' do
      let(:subject) { described_class.new(transfer: g_to_g) }
      before do
        goal.goal_ledger_items.create(
          credit_amount_in_cents: 50_000,
          ending_balance_in_cents: 50_000,
          source: user
        )
      end

      it 'validates the transfer' do
        expect(subject).to receive(:validate_transfer)
        subject.process
      end

      it 'debits the expected amount from the goal and credits to the target goal' do
        expect(goal.balance_in_cents).to eq 50_000
        expect(goal2.balance_in_cents).to eq 0
        expect { subject.process }.to change(GoalLedgerItem, :count).by(2)
        expect(goal.reload.balance_in_cents).to eq 40_000
        expect(goal2.reload.balance_in_cents).to eq 10_000
      end
    end
  end

  describe '#from_has_funds' do
    context 'where from is an account' do
      let(:subject) { described_class.new(transfer: a_to_g) }

      it 'returns true if the account has enough funds' do
        allow_any_instance_of(Accounts::Balance).to receive(
          :fetch
        ).and_return OpenStruct.new(
                                     current_balance: 200_000,
                                     available_balance: 200_000
                                   )
        expect(subject.from_has_funds).to eq true
      end

      it 'returns false if the account doesnt have enough funds' do
        allow_any_instance_of(Accounts::Balance).to receive(
          :fetch
        ).and_return OpenStruct.new(current_balance: 0, available_balance: 0)
        expect(subject.from_has_funds).to eq false
      end
    end

    context 'where from is a goal' do
      it 'returns true if the goal has enough funds' do
        expect(goal).to receive(:balance_in_cents).and_return 20_000
        expect(subject.from_has_funds).to eq true
      end

      it 'returns false if the goal doesnt have enough funds' do
        expect(goal).to receive(:balance_in_cents).and_return 0
        expect(subject.from_has_funds).to eq false
      end
    end
  end

  describe '#debit_from' do
    let(:subject) { described_class.new(transfer: g_to_a) }

    before do
      goal.goal_ledger_items.create(
        credit_amount_in_cents: 50_000,
        ending_balance_in_cents: 50_000,
        source: user
      )
    end
    it 'creates a debit ledger item for the goal' do
      expect { subject.debit_from }.to change(
        goal.goal_ledger_items,
        :count
      ).by 1
      li = goal.goal_ledger_items.last
      expect(li.debit_amount_in_cents).to eq g_to_a.amount_in_cents
      expect(li.source).to eq g_to_a
      expect(li.ending_balance_in_cents).to eq 40_000
    end

    it 'raises an error if the ledger item could not be created' do
      expect(goal.goal_ledger_items).to receive(
        :create
      ).and_return GoalLedgerItem.new
      expect { subject.debit_from }.to raise_error(
        FailedTransferError,
        "Goal #{goal.id} was unable to be transferred from"
      )
    end

    it 'returns nil without adjusting the ledger if the from is not a Goal' do
      handler = described_class.new(transfer: a_to_g)
      expect { handler.debit_from }.to_not change(GoalLedgerItem, :count)
      expect(handler.debit_from).to eq nil
    end
  end

  describe '#credit_to' do
    let(:subject) { described_class.new(transfer: a_to_g) }

    before do
      allow_any_instance_of(Accounts::Balance).to receive(
        :fetch
      ).and_return OpenStruct.new(
                                   current_balance: 200_000,
                                   available_balance: 200_000
                                 )
    end

    it 'creates a credit ledger item for the goal' do
      expect { subject.credit_to }.to change(
        goal.goal_ledger_items,
        :count
      ).by 1
      li = goal.goal_ledger_items.last
      expect(li.credit_amount_in_cents).to eq a_to_g.amount_in_cents
      expect(li.source).to eq a_to_g
      expect(li.ending_balance_in_cents).to eq 10_000
    end

    it 'raises an error if the ledger item could not be created' do
      expect(goal.goal_ledger_items).to receive(
        :create
      ).and_return GoalLedgerItem.new
      expect { subject.credit_to }.to raise_error(
        FailedTransferError,
        "Goal #{goal.id} was unable to be transferred to"
      )
    end

    it 'returns nil without adjusting the ledger if the to is not a Goal' do
      handler = described_class.new(transfer: g_to_a)
      expect { handler.credit_to }.to_not change(GoalLedgerItem, :count)
      expect(handler.credit_to).to eq nil
    end
  end
end
