require 'rails_helper'

RSpec.describe BillPayments::RelatedTransferCreator, :include_vault_client do
  let_it_be(:account, reload: true) { create :account, :with_limits }
  let_it_be(:user) { account.users.first }
  let(:bill) do
    create :bill,
           :autopay,
           :skip_payment_creation,
           account: account,
           creator: user,
           notes: 'For something with utility'
  end
  let(:bp) { create :bill_payment, account: account, bill: bill }

  subject { described_class.new(bill_payment: bp) }

  describe '#process' do
    it 'creates a new related transfer if all is well' do
      expect { subject.process }.to change { bp.reload.transfer }
        .from(nil)
        .to(
          an_object_having_attributes(
            amount_in_cents: bp.amount_in_cents,
            from: bill.from,
            context: PaySomeone::Query::CONTEXT,
            memo: user.name,
            to: bill.counterparty,
            notes: bill.notes,
            process_on: bp.due_date,
            source: bp
          )
        )
    end

    context 'bill is not autopayable' do
      let(:bill) do
        create :bill,
               :skip_payment_creation,
               account: account,
               creator: user,
               notes: 'For something with utility'
      end

      it 'does not create the transfer' do
        expect { subject.process }.to_not change { Transfer.count }
      end

      it 'returns errors' do
        subject.process
        expect(subject.errors).to eq [
             {
               error: 'This bill is not currently set up for auto-pay.',
               field: 'bill'
             }
           ]
      end
    end

    context 'transfer already exists' do
      let!(:xfer) { create :transfer, source: bp }

      it 'does not create the transfer' do
        expect { subject.process }.to_not change { Transfer.count }
      end

      it 'returns errors' do
        subject.process
        expect(subject.errors).to eq [
             {
               error:
                 "This bill already has an existing payment for #{bp.due_date.strftime('%B %-d')}.",
               field: 'transfer'
             }
           ]
      end
    end

    context 'limits would be exceeded' do
      let(:other_account) { create :account }
      let(:other_user) { other_account.users.first }
      let(:bill) do
        create :bill,
               :autopay,
               :skip_payment_creation,
               account: other_account,
               creator: other_user,
               notes: 'For something with utility'
      end
      let(:bp) { create :bill_payment, account: other_account, bill: bill }

      it 'does not create the transfer' do
        expect { subject.process }.to_not change { Transfer.count }
      end

      it 'returns errors' do
        subject.process
        expect(subject.errors).to eq [
             {
               error:
                 "This transfer will exceed your limit on #{bp.due_date.strftime('%B %-d')}. Either edit the amount or move it to another day.",
               field: 'amount_in_cents'
             }
           ]
      end
    end
  end
end
