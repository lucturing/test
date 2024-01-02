require 'rails_helper'

RSpec.describe Transactions::HoldReleaser do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:goal) { create(:goal, account: account, creator: user) }
  let(:parent) { create(:tran, account: account, amount_in_cents: 100) }

  let(:tx) do
    create(
      :tran,
      account: account,
      pending: true,
      scheduled_settlement_at: Date.today,
      goal: goal,
      amount_in_cents: 10,
      parent: parent
    )
  end

  let(:subject) { described_class.new(tx: tx) }

  describe '.enqueue_hold_releases' do
    let!(:tx2) do
      create(
        :tran,
        account: account,
        pending: true,
        scheduled_settlement_at: 1.day.from_now,
        goal: goal,
        amount_in_cents: 10,
        parent: parent
      )
    end
    let!(:tx3) do
      create(
        :tran,
        account: account,
        pending: false,
        scheduled_settlement_at: Date.today,
        hold_released_at: Time.current,
        goal: goal,
        amount_in_cents: 10,
        parent: parent
      )
    end

    it 'enqueues a job for eligible transaction holds' do
      expect(Transactions::HoldReleaserJob).to receive(:perform_later).with(
        id: tx.id
      )
      described_class.enqueue_hold_releases
    end
  end

  describe '#new' do
    it 'expects a transaction' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#adjuster' do
    it 'instantiates the subaccount adjuster' do
      expect(Transactions::SubaccountAdjuster).to receive(:new)
        .with(tx: tx, subaccount: goal)
        .and_call_original
      expect(subject.adjuster).to be_a Transactions::SubaccountAdjuster
    end
  end

  describe '#eligible_for_release' do
    context 'for a credit' do
      it 'returns true if its eligible' do
        expect(subject.eligible_for_release).to eq true
      end

      it 'returns false if this tx already has been applied' do
        goal.ledger_items.create(
          credit_amount_in_cents: 10,
          ending_balance_in_cents: 10,
          source: tx
        )
        expect(subject.eligible_for_release).to eq false
      end

      it "returns false if this tx's parent was applied to the goal" do
        goal.ledger_items.create(
          credit_amount_in_cents: 10,
          ending_balance_in_cents: 10,
          source: parent
        )
        expect(subject.eligible_for_release).to eq false
      end
    end

    context 'for a debit' do
      let!(:li) do
        goal.ledger_items.create(
          credit_amount_in_cents: 500,
          ending_balance_in_cents: 500,
          source: Admin.system_account
        )
      end

      before { tx.update(amount_in_cents: -10) }

      it 'returns true if its eligible' do
        expect(subject.eligible_for_release).to eq true
      end

      it 'returns false if this tx already has been applied' do
        goal.ledger_items.create(
          credit_amount_in_cents: 10,
          ending_balance_in_cents: 10,
          source: tx
        )
        expect(subject.eligible_for_release).to eq false
      end

      it "returns false if this tx's parent was applied to the goal" do
        goal.ledger_items.create(
          credit_amount_in_cents: 10,
          ending_balance_in_cents: 10,
          source: parent
        )
        expect(subject.eligible_for_release).to eq false
      end

      it 'returns false if the tx balance exceeds the goal balance' do
        tx.update(amount_in_cents: -501)
        expect(subject.eligible_for_release).to eq false
      end
    end
  end

  describe '#process' do
    it 'doesnt do anything if the tx isnt pending' do
      tx.update(pending: false)
      expect { subject.process }.to_not change(LedgerItem, :count)
    end

    it 'doesnt do anything if the tx has already been released' do
      tx.update(hold_released_at: 1.day.ago)
      expect { subject.process }.to_not change(LedgerItem, :count)
    end

    it 'doesnt do anything if the tx doesnt have a goal' do
      tx.update(goal: nil)
      expect { subject.process }.to_not change(LedgerItem, :count)
    end

    context 'for an unreleasable tx' do
      it 'archives the tx and doesnt adjust anything' do
        expect(subject).to receive(:eligible_for_release).and_return false
        expect { subject.process }.to_not change(LedgerItem, :count)
        expect(tx.archived_reason).to eq 'Ineligible for funds release'
      end
    end

    context 'for a credit transaction' do
      it 'applies a credit to the goal and releases the hold' do
        expect { subject.process }.to(
          change { goal.reload.balance_in_cents }.from(0).to(tx.amount_in_cents)
        )
        expect(tx.reload.pending).to eq false
        expect(tx.hold_released_at).to_not eq nil
      end
    end

    context 'for a debit transaction' do
      before do
        tx.update(amount_in_cents: -10)
        goal.ledger_items.create(
          credit_amount_in_cents: 500,
          ending_balance_in_cents: 500,
          source: Admin.system_account
        )
      end

      it 'applies a debit to the goal and releases the hold' do
        expect(goal.balance_in_cents).to eq 500
        subject.process
        expect(goal.reload.balance_in_cents).to eq 490
        expect(tx.reload.pending).to eq false
        expect(tx.hold_released_at).to_not eq nil
      end

      it 'doesnt apply a debit to the goal if for some reason the adjustment fails' do
        expect(subject.adjuster).to receive(:apply_debit).and_return nil
        expect { subject.process }.to change(ErrorLog, :count).by(1)
        expect(goal.reload.balance_in_cents).to eq 500
        expect(tx.reload.pending).to eq true
        expect(tx.hold_released_at).to eq nil
        log = ErrorLog.find_by(source: tx)
        expect(log.location).to eq 'Transactions::HoldReleaser#process'
        expect(log.data).to eq({ id: tx.id, goal_id: goal.id }.stringify_keys)
        expect(
          log.message
        ).to eq 'Funds release on a debit transaction could not be applied to goal'
      end
    end
  end
end
