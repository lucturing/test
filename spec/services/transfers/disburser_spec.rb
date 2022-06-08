require 'rails_helper'

RSpec.describe Transfers::Disburser do
  let(:account) { create(:account, :miser) }
  let(:user) { account.users.first }
  let(:counterparty) do
    create(:counterparty, creator: user, name: 'Bank of Kev')
  end
  let(:goal) do
    create(:goal, creator: user, account: account, nickname: 'Mattress Fund')
  end
  let(:bill_reserve) do
    create(
      :bill_reserve,
      creator: user,
      account: account,
      nickname: 'Diaper Subscription'
    )
  end
  let(:transfer) do
    create(
      :transfer,
      creator: user,
      from: counterparty,
      to: goal,
      amount_in_cents: 500_00
    )
  end
  let(:tx) { create(:tran, amount_in_cents: 500_00, transfer: transfer) }

  let(:subject) { described_class.new(tx: tx) }

  describe '#new' do
    it 'requires a tx' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#process' do
    it 'does nothing if the tx doesnt have a transfer' do
      tx.update(transfer: nil)
      expect { subject }.to_not change(Tran, :count)
    end

    it 'does nothing if the transfer isnt persisted' do
      transfer.destroy
      tx.reload
      expect { subject }.to_not change(Tran, :count)
    end

    it 'updates the transaction appeared at on the transfer if its not set' do
      expect(transfer.transaction_appeared_at).to eq nil
      subject.process
      expect(transfer.reload.transaction_appeared_at).to_not eq nil
    end

    it 'updates the transaction appeared at on the transfer source if its a billpayment' do
      bill = create(:bill, creator: user)
      transfer.update(source: bill.bill_payments.first)
      expect(transfer.transaction_appeared_at).to eq nil
      subject.process
      expect(transfer.reload.transaction_appeared_at).to_not eq nil
      expect(transfer.source.reload.transaction_appeared_at).to_not eq nil
    end

    it 'does not updates the transaction appeared at on the transfer source if its a billpayment with trans already associated' do
      transfer.update(
        source: create(:bill_payment, trans: create_list(:tran, 1))
      )
      expect(transfer.transaction_appeared_at).to eq nil
      subject.process
      expect(transfer.reload.transaction_appeared_at).to_not eq nil
      expect(transfer.source.reload.transaction_appeared_at).to eq nil
    end

    it 'triggers the transfer to update its completion estimate now that the transaction is here' do
      expect(subject.transfer).to receive(:update_completion_estimate)
      subject.process
    end

    context 'for a transfer with no multi disbursements' do
      it 'calls to handle the direct applier' do
        expect(subject).to receive(:handle_direct)
        subject.process
      end
    end

    context 'for a transfer with multiple disbursements' do
      let!(:disbursement_1) do
        Disbursement.create(
          source: transfer,
          creator: user,
          effects: [{ to_id: goal.id, to_type: 'Goal', amount_in_cents: 25_00 }]
        )
      end
      let!(:disbursement_2) do
        Disbursement.create(
          source: transfer,
          creator: user,
          effects: [
            {
              to_id: bill_reserve.id,
              to_type: 'BillReserve',
              amount_in_cents: 30_00
            }
          ]
        )
      end

      it 'handles each disbursement' do
        expect(subject).to receive(:handle_disbursement)
          .with(disbursement_1)
          .and_call_original
        expect(subject).to receive(:handle_disbursement)
          .with(disbursement_2)
          .and_call_original
        expect(subject).to_not receive(:handle_direct)
        subject.process
      end
    end
  end

  describe '#handle_direct' do
    it 'does nothing if the transfer to isnt a goal' do
      tx.transfer.update(to: account)
      expect { subject.handle_direct }.to_not change(Tran, :count)
    end

    it 'does nothing if the subaccount cant be found (like belongs to someone else)' do
      tx.transfer.to.update(account: create(:account))
      expect { subject.handle_direct }.to_not change(Tran, :count)
    end

    it 'does nothing if the subaccount is there but is archived' do
      tx.transfer.to.update(archived_at: Time.current)
      expect { subject.handle_direct }.to_not change(Tran, :count)
    end

    context 'for a transfer from goal to counterparty' do
      let(:transfer) do
        create(
          :transfer,
          creator: user,
          from: goal,
          to: counterparty,
          amount_in_cents: 10
        )
      end
      let!(:tx) do
        create(
          :tran,
          amount_in_cents: -10,
          transfer: transfer,
          account: account
        )
      end

      before do
        goal.ledger_items.create(
          credit_amount_in_cents: 100,
          ending_balance_in_cents: 100,
          source: Admin.system_account
        )
      end

      it 'creates a transaction removing the funds from the goal' do
        allow_any_instance_of(Transactions::HoldReleaser).to receive(
          :process
        ).and_return true
        expect { subject.handle_direct }.to change(Tran, :count).by(1)
        child_tx = Tran.find_by(parent: tx)
        expect(child_tx.name).to eq "sent funds to #{counterparty.nickname}"
        expect(
          child_tx.description
        ).to eq "sent funds to #{counterparty.nickname}"
        expect(child_tx.amount_in_cents).to eq -10
        expect(child_tx.goal).to eq goal
        expect(child_tx.occurred_at).to eq tx.occurred_at
        expect(child_tx.processed_data_at).to_not eq nil
        expect(child_tx.code).to eq 'subaccount_disbursement'
        expect(child_tx.account).to eq account
        expect(child_tx.original_category).to eq 'transfer'
        expect(child_tx.category).to eq user.categories.find_by(
             name: 'transfer'
           )
        expect(child_tx.pending).to eq true
        expect(child_tx.release_hold_on).to eq transfer.completion_estimate
      end

      it 'instantly releases the hold' do
        hr = Transactions::HoldReleaser.new(tx: build(:tran))
        expect(hr).to receive(:process)
        expect(Transactions::HoldReleaser).to receive(:new).and_return hr
        subject.handle_direct
      end
    end

    context 'for a transfer from bill_reserve to counterparty' do
      let(:transfer) do
        create(
          :transfer,
          creator: user,
          from: bill_reserve,
          to: counterparty,
          amount_in_cents: 10
        )
      end
      let!(:tx) do
        create(
          :tran,
          amount_in_cents: -10,
          transfer: transfer,
          account: account
        )
      end

      before do
        bill_reserve.ledger_items.create(
          credit_amount_in_cents: 100,
          ending_balance_in_cents: 100,
          source: Admin.system_account
        )
      end

      it 'creates a transaction removing the funds from the goal' do
        allow_any_instance_of(Transactions::HoldReleaser).to receive(
          :process
        ).and_return true
        expect { subject.handle_direct }.to change(Tran, :count).by(1)
        child_tx = Tran.find_by(parent: tx)
        expect(child_tx.name).to eq "sent funds to #{counterparty.nickname}"
        expect(
          child_tx.description
        ).to eq "sent funds to #{counterparty.nickname}"
        expect(child_tx.amount_in_cents).to eq -10
        expect(child_tx.subaccount).to eq bill_reserve
        expect(child_tx.occurred_at).to eq tx.occurred_at
        expect(child_tx.processed_data_at).to_not eq nil
        expect(child_tx.code).to eq 'subaccount_disbursement'
        expect(child_tx.account).to eq account
        expect(child_tx.original_category).to eq 'transfer'
        expect(child_tx.category).to eq user.categories.find_by(
             name: 'transfer'
           )
        expect(child_tx.pending).to eq true
        expect(child_tx.release_hold_on).to eq transfer.completion_estimate
      end

      it 'instantly releases the hold' do
        hr = Transactions::HoldReleaser.new(tx: build(:tran))
        expect(hr).to receive(:process)
        expect(Transactions::HoldReleaser).to receive(:new).and_return hr
        subject.handle_direct
      end
    end

    context 'for a transfer from counterparty to goal' do
      let(:transfer) do
        create(
          :transfer,
          creator: user,
          from: counterparty,
          to: goal,
          amount_in_cents: 10
        )
      end
      let!(:tx) do
        create(:tran, amount_in_cents: 10, transfer: transfer, account: account)
      end

      it 'creates a transaction apply the funds from the bill_reserve on release' do
        expect { subject.handle_direct }.to change(Tran, :count).by(1)
        child_tx = Tran.find_by(parent: tx)
        expect(child_tx.name).to eq "added funds to #{goal.nickname}"
        expect(child_tx.description).to eq "added funds to #{goal.nickname}"
        expect(child_tx.amount_in_cents).to eq 10
        expect(child_tx.goal).to eq goal
        expect(child_tx.occurred_at).to eq tx.occurred_at
        expect(child_tx.processed_data_at).to_not eq nil
        expect(child_tx.code).to eq 'subaccount_disbursement'
        expect(child_tx.account).to eq account
        expect(child_tx.original_category).to eq 'transfer'
        expect(child_tx.category).to eq user.categories.find_by(
             name: 'transfer'
           )
        expect(child_tx.pending).to eq false
        expect(child_tx.release_hold_on).to eq transfer.completion_estimate
      end

      it 'instantly releases the hold' do
        expect(Transactions::HoldReleaser).to receive(:new).and_call_original
        subject.handle_direct
      end
    end

    context 'for a transfer from counterparty to bill_reserve' do
      let(:transfer) do
        create(
          :transfer,
          creator: user,
          from: counterparty,
          to: bill_reserve,
          amount_in_cents: 10
        )
      end
      let!(:tx) do
        create(:tran, amount_in_cents: 10, transfer: transfer, account: account)
      end

      it 'creates a transaction apply the funds from the bill_reserve on release' do
        expect { subject.handle_direct }.to change(Tran, :count).by(1)
        child_tx = Tran.find_by(parent: tx)
        expect(child_tx.name).to eq "added funds to #{bill_reserve.nickname}"
        expect(
          child_tx.description
        ).to eq "added funds to #{bill_reserve.nickname}"
        expect(child_tx.amount_in_cents).to eq 10
        expect(child_tx.subaccount).to eq bill_reserve
        expect(child_tx.occurred_at).to eq tx.occurred_at
        expect(child_tx.processed_data_at).to_not eq nil
        expect(child_tx.code).to eq 'subaccount_disbursement'
        expect(child_tx.account).to eq account
        expect(child_tx.original_category).to eq 'transfer'
        expect(child_tx.category).to eq user.categories.find_by(
             name: 'transfer'
           )
        expect(child_tx.pending).to eq false
        expect(child_tx.release_hold_on).to eq transfer.completion_estimate
      end

      it 'instantly releases the hold' do
        expect(Transactions::HoldReleaser).to receive(:new).and_call_original
        subject.handle_direct
      end
    end

    describe '#handle_disbursement' do
      let(:transfer) do
        create(
          :transfer,
          creator: user,
          from: counterparty,
          to: account,
          amount_in_cents: 10
        )
      end

      let!(:tx) do
        create(:tran, amount_in_cents: 10, transfer: transfer, account: account)
      end

      let!(:disbursement) do
        Disbursement.create(
          source: transfer,
          creator: user,
          effects: [{ to_id: goal.id, to_type: 'Goal', amount_in_cents: 10 }]
        )
      end
      let(:run) { subject.handle_disbursement(disbursement) }

      it 'doesnt do anything if the disbursement is already processed' do
        disbursement.update(processed_at: Time.current)
        expect { run }.to_not change(Tran, :count)
      end

      it 'doesnt do anything if the effect of the disbursement isnt a goal' do
        disbursement.update(
          effects: [
            { to_id: account.id, to_type: 'Account', amount_in_cents: 10 }
          ]
        )
        expect { run }.to_not change(Tran, :count)
      end

      it 'doesnt do anything if the target of the effect cant be found' do
        goal.update(account: create(:account))
        expect { run }.to_not change(Tran, :count)
      end

      it 'creates a transaction to apply the funds to the target' do
        expect { run }.to change(Tran, :count).by(1)
        child_tx = Tran.find_by(parent: tx)
        expect(child_tx.name).to eq "moved $0.10 to #{goal.nickname}"
        expect(child_tx.description).to eq "moved $0.10 to #{goal.nickname}"
        expect(child_tx.amount_in_cents).to eq 10
        expect(child_tx.goal).to eq goal
        expect(child_tx.occurred_at).to eq tx.occurred_at
        expect(child_tx.processed_data_at).to_not eq nil
        expect(child_tx.code).to eq 'subaccount_disbursement'
        expect(child_tx.account).to eq account
        expect(child_tx.original_category).to eq 'transfer'
        expect(child_tx.category).to eq user.categories.find_by(
             name: 'transfer'
           )
        expect(child_tx.pending).to eq false
        expect(child_tx.release_hold_on).to eq transfer.completion_estimate
      end

      it 'marks the disbursement as processed' do
        expect(disbursement.processed_at).to eq nil
        run
        expect(disbursement.reload.processed_at).to_not eq nil
      end
    end
  end
end
