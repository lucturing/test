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
  let(:goal) { create(:goal, creator: user, user_ids: account.user_ids) }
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
    before { disbursement }

    it 'returns false if theres no transfer for the transaction' do
      tx.update(transfer_id: nil)
      expect(subject.process).to eq false
    end

    it 'runs the expected effects of the disbursement' do
      expect(goal.balance_in_cents).to eq 0
      expect { subject.process }.to change(GoalLedgerItem, :count).by(1)
      expect(goal.reload.balance_in_cents).to eq 2500
    end

    it 'marks the disbursement as processed' do
      expect(disbursement.processed_at).to eq nil
      subject.process
      expect(disbursement.reload.processed_at).to_not eq nil
    end

    it 'wont process an already processed disbursement' do
      disbursement.update(processed_at: Time.now.utc)
      expect { subject.process }.to_not change(GoalLedgerItem, :count)
    end

    context 'with a counterparty disbursement' do
      let!(:disbursement) do
        Disbursement.create(
          source: transfer,
          creator: user,
          effects: [
            { to_id: goal.id, to_type: 'Goal', amount_in_cents: 2500 },
            {
              to_id: counterparty.id,
              to_type: counterparty.class.to_s,
              amount_in_cents: 3000
            }
          ]
        )
      end
      it 'rejects the counterparty effect but processes the goal' do
        expect(goal.balance_in_cents).to eq 0
        expect { subject.process }.to change(ErrorLog, :count).by(1)
        expect(goal.reload.balance_in_cents).to eq 2500
        expect(
          ErrorLog.last.message
        ).to eq "Attempted disbursement to Counterparty ##{
             counterparty.id
           } could not be processed"
      end
    end
  end
end
