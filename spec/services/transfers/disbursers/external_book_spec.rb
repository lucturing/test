require 'rails_helper'

RSpec.describe Transfers::Disbursers::ExternalBook do
  let(:account) { create(:account) }
  let(:account2) { create(:account, owners: [user]) }
  let(:user) { account.users.first }
  let(:goal) do
    create(:goal, creator: user, account: account, nickname: 'Mattress')
  end
  let(:goal2) do
    create(:goal, creator: user, account: account2, nickname: 'Couch')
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
      from: goal,
      to: goal2,
      creator: user,
      amount_in_cents: 1_00,
      scheduled_settlement: Time.current
    )
  end
  let!(:debit_tx) do
    create(:tran, amount_in_cents: -100, transfer: transfer, account: account)
  end
  let!(:credit_tx) do
    create(:tran, amount_in_cents: 100, transfer: transfer, account: account2)
  end

  let(:subject) { described_class.new(tx: credit_tx) }

  describe '#new' do
    it 'requires a tx' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#process' do
    it 'does nothing if transaction is still pending' do
      credit_tx.update(pending: true)
      expect { subject.process }.to_not change(Tran, :count)
    end

    it 'does nothing if the transaction amount is $0' do
      credit_tx.update(amount_in_cents: 0)
      expect { subject.process }.to_not change(Tran, :count)
    end

    it 'does nothing if the target account is null' do
      expect(subject).to receive(:target_account).and_return nil
      expect { subject.process }.to_not change(Tran, :count)
    end

    it 'does nothing if the target account is closed' do
      account2.update(closed_at: Time.current)
      expect { subject.process }.to_not change(Tran, :count)
    end

    it 'does nothing if the target subaccount is archived' do
      goal2.update(archived_at: Time.current)
      expect { subject.process }.to_not change(Tran, :count)
    end

    context 'for a credit transaction' do
      let(:subject) { described_class.new(tx: credit_tx) }

      it 'creates a child transaction for the goal with appropriate values' do
        expect { subject.process }.to change(Tran, :count).by(1)
        expect(subject.child_tx).to_not eq nil
        expect(subject.child_tx).to have_attributes(
          {
            account: account2,
            subaccount: goal2,
            amount_in_cents: 100,
            occurred_at: credit_tx.occurred_at,
            display_date: credit_tx.display_date,
            parent: credit_tx,
            transfer: transfer,
            name: "moved $1.00 to #{user.first_name.possessive} Zeta account",
            owner: transfer.creator,
            description:
              "#{user.first_name.possessive} transfer to #{user.first_name.possessive} Zeta account"
          }
        )
        expect(subject.child_tx.scheduled_settlement_at.iso8601).to eq transfer
             .scheduled_settlement.iso8601
      end

      it 'releases the hold on the tx if the child tx saves' do
        hr = Transactions::HoldReleaser.new(tx: build(:tran))
        expect(hr).to receive(:process)
        expect(Transactions::HoldReleaser).to receive(:new).and_return hr
        subject.process
      end
    end

    context 'for a debit transaction' do
      let(:subject) { described_class.new(tx: debit_tx) }

      it 'creates a child transaction for the goal with appropriate values' do
        expect { subject.process }.to change(Tran, :count).by(1)
        expect(subject.child_tx).to_not eq nil
        expect(subject.child_tx).to have_attributes(
          {
            account: account,
            subaccount: goal,
            amount_in_cents: -100,
            occurred_at: debit_tx.occurred_at,
            display_date: debit_tx.display_date,
            parent: debit_tx,
            transfer: transfer,
            name: "moved $1.00 to #{user.first_name.possessive} Zeta account",
            owner: transfer.creator,
            description:
              "#{user.first_name.possessive} transfer to #{user.first_name.possessive} Zeta account"
          }
        )
      end

      it 'releases the hold on the tx if the child tx saves' do
        hr = Transactions::HoldReleaser.new(tx: build(:tran))
        expect(hr).to receive(:process)
        expect(Transactions::HoldReleaser).to receive(:new).and_return hr
        subject.process
      end
    end
  end
end
