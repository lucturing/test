require 'rails_helper'

RSpec.describe BillPayments::Editor, :include_vault_client do
  let!(:user) { account.users.first }
  let(:account) { create :account, :with_limits }
  let(:bp) do
    create :bill_payment,
           bill: create(:bill, :skip_payment_creation, account:),
           account:
  end

  subject { described_class.new(bill_payment: bp, **params) }

  describe '#process' do
    let(:params) do
      {
        amount_in_cents: 20_00,
        due_date: 1.day.from_now.to_date,
        memo: 'From Gorgeous George',
        status: 'completed'
      }
    end

    it 'updates the expected fields' do
      expect(subject.process).to eq true
      expect(subject.errors).to be_blank
      expect(bp).to have_attributes(
        amount_in_cents: 20_00,
        user_edited_amount: false,
        due_date: 1.day.from_now.to_date,
        user_edited_due_date: false,
        memo: 'From Gorgeous George',
        status: 'completed'
      )
    end

    context 'an invalid bill payment status update' do
      let(:params) { { status: 'error' } }

      it 'returns errors' do
        expect(subject.process).to eq false
        expect(subject.errors).to eq [
          { error: 'Cannot assign the bill payment an invalid status.',
            field: 'status' }
        ]
      end

      it 'does not update the bill payment' do
        expect { subject.process }.to_not(change { bp.reload.status })
      end
    end

    context 'bill payment is already associated with a transaction' do
      let!(:tx) { create :tran, bill_payment: bp }

      it 'returns errors' do
        expect(subject.process).to eq false
        expect(subject.errors).to eq [
          { error: 'Cannot change the status of a bill payment assigned to a transaction.',
            field: 'status' }
        ]
      end

      it 'does not update the bill payment' do
        expect { subject.process }.to_not(change { bp.reload.status })
      end
    end

    context 'bill payment is autopay and has an unsent transfer' do
      let!(:bill) do
        create :bill,
               :autopay,
               account:,
               amount_in_cents: 10_00,
               creator: user
      end
      let(:bp) { bill.bill_payments.first }

      let(:params) do
        {
          amount_in_cents: 20_00,
          due_date: 1.day.from_now.to_date,
          editor: user,
          memo: 'From Marvelous Megan'
        }
      end

      it 'updates the expected fields' do
        expect(subject.process).to eq true
        expect(subject.errors).to be_blank
        expect(bp).to have_attributes(
          amount_in_cents: 20_00,
          user_edited_amount: true,
          due_date: 1.day.from_now.to_date,
          user_edited_due_date: true,
          memo: 'From Marvelous Megan'
        )
      end

      it 'updates the transfer amount as well' do
        expect { subject.process }.to(
          change do
            bp.transfer.reload.amount_in_cents
          end
          .from(10_00)
          .to(20_00)
        )
      end
    end

    context 'bill payment is not editable' do
      before { bp.error! }

      it 'returns errors' do
        expect(subject.process).to eq false
        expect(subject.errors).to eq [
          { error: 'This bill payment is no longer editable.', field: 'id' }
        ]
      end

      it 'does not update the bill payment' do
        expect { subject.process }.to_not(change { bp.reload.attributes })
      end

      context 'but status is editable' do
        let(:params) { { status: 'completed' } }

        it 'updates the status' do
          expect(subject.process).to eq true
          expect(bp.reload.status).to eq 'completed'
        end
      end
    end

    context 'due date is invalid' do
      let(:params) { { due_date: 1.day.ago } }

      it 'returns errors' do
        expect(subject.process).to eq false
        expect(subject.errors).to eq [
          { error: 'Due date cannot be in the past.', field: 'due_date' }
        ]
      end

      it 'does not update the bill payment' do
        expect { subject.process }.to_not(change { bp.reload.amount_in_cents })
      end
    end

    context 'amount in cents is invalid' do
      let(:params) { { amount_in_cents: 0 } }

      it 'returns errors' do
        expect(subject.process).to eq false
        expect(subject.errors).to eq [
          { error: 'Must be a positive amount.', field: 'amount_in_cents' }
        ]
      end

      it 'does not update the bill payment' do
        expect { subject.process }.to_not(change { bp.reload.amount_in_cents })
      end
    end

    context 'bill is autopay and amount in cents change would exceed limits' do
      let(:account) { create :account }
      let!(:bill) do
        create :bill,
               :autopay,
               account:,
               amount_in_cents: 10_00,
               creator: user
      end
      let(:bp) { bill.bill_payments.first }

      let(:params) { { amount_in_cents: 20_00, editor: user } }

      it 'returns errors' do
        expect(subject.process).to eq false
        expect(subject.errors).to eq [
          { error: 'This bill payment is no longer editable.', field: 'id' }
        ]
      end

      it 'does not update the bill payment' do
        expect { subject.process }.to_not(change { bp.reload.amount_in_cents })
      end
    end

    context 'bill payment has a sent transfer' do
      let(:account) { create :account }
      let!(:bill) do
        create :bill,
               :autopay,
               account:,
               amount_in_cents: 10_00,
               creator: user
      end
      let(:bp) { bill.bill_payments.first }
      let!(:xfer) { create :transfer, processed_at: Time.current, source: bp }

      it 'returns errors' do
        subject.process
        expect(subject.errors).to eq [
          { error: 'This bill payment is no longer editable.', field: 'id' }
        ]
      end

      it 'does not update the bill payment' do
        expect { subject.process }.to_not(change { bp.reload.amount_in_cents })
      end
    end
  end
end
