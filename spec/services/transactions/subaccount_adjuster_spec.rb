require 'rails_helper'

RSpec.describe Transactions::SubaccountAdjuster do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:tx) { create(:tran, account: account) }
  let!(:goal) { create(:goal, account: account, creator: user) }
  let!(:bill_reserve) { create(:bill_reserve, account: account, creator: user) }

  let(:subject) { described_class.new(tx: tx, subaccount: goal) }

  describe '#initialize' do
    it 'expects arguments' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { described_class.new(tx: tx) }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#apply' do
    it 'does nothing if the transaction already has a goal associated' do
      tx.update(goal_id: goal.id)
      expect(subject.apply).to eq false
      expect(tx.reload.goal_id).to eq goal.id
      expect(subject.errors).to eq [{ tx: 'already belongs to a goal' }]
    end

    it 'does nothing if the transaction already has a bill reserve associated' do
      tx.update(subaccount_id: bill_reserve.id)
      expect(subject.apply).to eq false
      expect(tx.reload.subaccount_id).to eq bill_reserve.id
      expect(subject.errors).to eq [{ tx: 'already belongs to a bill reserve' }]
    end

    it 'does nothing if the goal doesnt have access to the account' do
      goal.update(account: create(:account))
      expect(subject.apply).to eq false
      expect(tx.reload.goal_id).to eq nil
      expect(goal.reload.balance_in_cents).to eq 0
      expect(subject.errors).to eq [
           { goal: 'Does not have access to that account' }
         ]
    end

    it 'does nothing if the bill reserve doesnt have access to the account' do
      bill_reserve.update!(account: create(:account))
      applier = described_class.new(tx: tx, subaccount: bill_reserve)
      expect(applier.apply).to eq false
      expect(tx.reload.subaccount_id).to eq nil
      expect(bill_reserve.reload.balance_in_cents).to eq 0
      expect(applier.errors).to eq [
           { bill_reserve: 'Does not have access to that account' }
         ]
    end

    context 'for a debit' do
      before do
        tx.update(amount_in_cents: -50_000)
        goal.ledger_items.create(
          source: user,
          credit_amount_in_cents: 120_000,
          ending_balance_in_cents: 120_000
        )
      end

      it 'does nothing if the transaction amount is a debit and exceeds the goal balance' do
        goal.ledger_items.last.update(ending_balance_in_cents: 10)

        expect(subject.apply).to eq false
        expect(tx.reload.goal_id).to eq nil
        expect(goal.reload.balance_in_cents).to eq 10
        expect(subject.errors).to eq [
             {
               tx:
                 'Cannot be associated - transaction amount exceeds goal balance'
             }
           ]
      end

      it 'debits the goal ledger if the amount is below the goal amount' do
        subject.apply
        expect(subject.errors).to eq []
        expect(tx.reload.goal_id).to eq goal.id
        expect(goal.reload.balance_in_cents).to eq 70_000
      end
    end

    context 'for a credit' do
      before do
        tx.update(amount_in_cents: 80_000)
        goal.ledger_items.create(
          source: user,
          credit_amount_in_cents: 120_000,
          ending_balance_in_cents: 120_000
        )
      end

      it 'does nothing and returns an error' do
        subject.apply
        expect(subject.errors).to eq [
             {
               tx:
                 "Credit transactions can't be applied to goals. Please transfer funds instead"
             }
           ]
        expect(tx.reload.goal_id).to eq nil
        expect(goal.reload.balance_in_cents).to eq 120_000
      end
    end
  end

  describe '#revert' do
    it 'does nothing if the transaction doesnt have a goal associated' do
      expect(subject.revert).to eq false
      expect(tx.reload.goal_id).to eq nil
      expect(subject.errors).to eq [{ tx: 'doesnt have a goal to unassociate' }]
    end

    context 'for a debit' do
      before do
        tx.update(amount_in_cents: -500)
        goal.ledger_items.create(
          source: user,
          credit_amount_in_cents: 1000,
          ending_balance_in_cents: 1000
        )
        described_class.new(tx: tx, subaccount: goal).apply
        expect(goal.reload.balance_in_cents).to eq 500
      end

      it 'credits the goal ledger and unassociates the goal from the transaction' do
        subject.revert

        expect(tx.reload.goal_id).to eq nil
        expect(goal.reload.balance_in_cents).to eq 1000
        expect(subject.errors).to eq []
      end
    end

    context 'for a credit when not allowed' do
      before do
        tx.update(amount_in_cents: 500, goal_id: goal.id)
        goal.ledger_items.create(
          source: tx,
          credit_amount_in_cents: 1000,
          ending_balance_in_cents: 1000
        )
        described_class.new(tx: tx, subaccount: goal).apply
      end

      it 'doesnt reverse the adjustment if not explicit and returns an error' do
        goal.ledger_items.last.update(ending_balance_in_cents: 10)
        expect(subject.revert).to eq false
        expect(goal.reload.balance_in_cents).to eq 10
        expect(subject.errors).to eq [
             {
               tx:
                 "Credit transactions can't be applied to goals. Please transfer funds instead"
             }
           ]
      end
    end

    context 'for a credit when allowing credit reverting' do
      it 'reverses the adjustment' do
        tx.update(amount_in_cents: 500, goal_id: goal.id)
        goal.ledger_items.create(
          source: tx,
          credit_amount_in_cents: 1000,
          ending_balance_in_cents: 1000
        )
        described_class.new(tx: tx, subaccount: goal).apply(allow_credit: true)
        goal.ledger_items.last.update(ending_balance_in_cents: 10)
        expect(subject.revert(allow_credit: true)).to_not eq false
        expect(goal.reload.balance_in_cents).to eq 0
        expect(subject.errors).to eq []
      end

      context 'when the tx amount doesnt match the LI amount thats being reverted' do
        before do
          tx.update(amount_in_cents: 500, goal_id: nil)

          # set an initial amount
          goal.ledger_items.create(
            source: user,
            credit_amount_in_cents: 3000,
            ending_balance_in_cents: 3000
          )

          # now apply the new tx credit
          applier = described_class.new(tx: tx, subaccount: goal)
          applier.apply(allow_credit: true)
          expect(goal.reload.balance_in_cents).to eq 3500

          @to_revert = goal.ledger_items.where(source: tx).last
          expect(@to_revert.credit_amount_in_cents).to eq 500
        end

        it 'reverses the proper amount' do
          tx.update(amount_in_cents: 22_500)
          described_class
            .new(tx: tx, subaccount: goal)
            .revert(allow_credit: true)
          expect(goal.reload.balance_in_cents).to eq 3000
        end
      end
    end
  end
end
