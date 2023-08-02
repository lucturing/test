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

  describe '#processor' do
    it 'uses the ExternalBook processor if its a book' do
      transfer.update_attribute(:provider, 'book')
      expect(subject.processor).to eq Transfers::Disbursers::ExternalBook
    end

    it 'uses general for others' do
      expect(subject.processor).to eq Transfers::Disbursers::General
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

    it 'calls the processor to handle the different approaches' do
      processor = subject.processor.new(tx: tx)
      expect(processor).to receive(:process)
      expect(subject.processor).to receive(:new).with(
        tx: tx
      ).and_return processor
      subject.process
    end

    context 'with a chargeable check' do
      let!(:fees_account) do
        create :internal_account, key: 'funding-book-mirror'
      end
      let(:transfer) do
        create(:transfer, :check, creator: user, amount_in_cents: 50_00)
      end

      before do
        stub_const('Transfers::Disburser::CHARGE_CHECK_FEES', true)
        allow_any_instance_of(InternalAdjustment).to receive(
          :process
        ).and_return true
      end

      it 'charges the check issue fee' do
        expect { subject.process }.to change(InternalAdjustment, :count).by(1)
        expect(InternalAdjustment.last.source).to eq transfer
      end
    end
  end
end
