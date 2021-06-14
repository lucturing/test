require 'rails_helper'

RSpec.describe Transfers::Disburser do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:counterparty) { create(:counterparty, creator: user) }
  let(:transfer) do
    create(
      :transfer,
      creator: user, from: counterparty, to: account, amount_in_cents: 50_000
    )
  end
  let(:goal) do
    create(:goal, account: account, creator: user, user_ids: account.user_ids)
  end
  let(:disbursement) do
    Disbursement.create(
      source: transfer,
      creator: user,
      effects: [{ to_id: goal.id, to_type: 'Goal', amount_in_cents: 2500 }]
    )
  end
  let(:tx) { create(:tran, amount_in_cents: 50_000, transfer_id: transfer.id) }

  let(:subject) { described_class.new(tx: tx) }

  describe '#new' do
    it 'requires a tx' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#process' do
    let(:completion_estimate) { 3.days.from_now }
    before do
      transfer.update(completion_estimate: completion_estimate)
      allow(subject.transfer).to receive(
        :update_completion_estimate
      ).and_return true
    end

    it 'returns false if theres no transfer for the transaction' do
      subject.transfer.destroy
      expect(subject.process).to eq false
    end

    it 'doesnt do anything if the transfer doesnt involve a goal' do
      subject.transfer.update(from: counterparty, to: account)
      expect { subject.process }.to_not change(PendingDisbursement, :count)
    end

    it 'ensures that the transaction appeared at timestamp is set on the transfer' do
      expect(transfer.transaction_appeared_at).to eq nil
      subject.process
      expect(transfer.reload.transaction_appeared_at).to eq tx.created_at
    end

    context 'for a transfer with disbursements present' do
      before { disbursement }

      it 'calls to process the disbursements' do
        expect(subject).to receive(:process_disbursements)
        subject.process
      end

      it 'runs the expected effects of the disbursement' do
        expect { subject.process }.to change(PendingDisbursement, :count).by(1)
        pd = transfer.pending_disbursements.last
        expect(pd.target).to eq goal
        expect(pd.amount_in_cents).to eq 2500
        expect(pd.tran).to eq tx
        expect(pd.process_on).to eq completion_estimate.to_date
      end

      it 'marks the disbursement as processed' do
        expect(disbursement.processed_at).to eq nil
        subject.process
        expect(disbursement.reload.processed_at).to_not eq nil
      end

      it 'wont process an already processed disbursement' do
        disbursement.update(processed_at: Time.now.utc)
        expect { subject.process }.to_not change(PendingDisbursement, :count)
      end
    end

    context 'for a transfer with no disbursements but a single target goal' do
      let(:transfer) do
        create(
          :transfer,
          creator: user, from: counterparty, to: goal, amount_in_cents: 50_000
        )
      end

      it 'calls to create a single target' do
        expect(subject).to receive(:process_single_target)
        subject.process
      end

      it 'creates the expected pending disbursement for a transfer to the goal' do
        expect { subject.process }.to change(PendingDisbursement, :count).by(1)
        pd = transfer.pending_disbursements.last
        expect(pd.target).to eq goal
        expect(pd.amount_in_cents).to eq transfer.amount_in_cents
        expect(pd.tran).to eq tx
        expect(pd.process_on).to eq completion_estimate.to_date
      end

      it 'creates the expected pending disbursement for a transfer from the goal and processes it' do
        subject.transfer.update(from: goal, to: counterparty)
        expect { subject.process }.to change(PendingDisbursement, :count).by(1)
        pd = transfer.pending_disbursements.last
        expect(pd.target).to eq goal
        expect(pd.amount_in_cents).to eq transfer.amount_in_cents * -1
        expect(pd.tran).to eq tx
        expect(pd.process_on).to eq completion_estimate.to_date
      end

      it 'marks the disbursement as processed' do
        expect(disbursement.processed_at).to eq nil
        subject.process
        expect(disbursement.reload.processed_at).to_not eq nil
      end

      it 'wont process an already processed disbursement' do
        disbursement.update(processed_at: Time.now.utc)
        expect { subject.process }.to_not change(PendingDisbursement, :count)
      end
    end
  end
end
