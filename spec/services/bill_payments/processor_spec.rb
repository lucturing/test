require 'rails_helper'

RSpec.describe BillPayments::Processor, :include_vault_client do
  let!(:user) { create :user }
  let!(:account) { create :account, :with_limits, owners: [user] }

  subject { described_class.new(bill_payment: bill_payment) }

  describe '#process' do
    let(:today) { Date.current }
    let!(:bill_payment) do
      create :bill_payment,
             account: account,
             due_date: today,
             bill: bill,
             payable: payable
    end

    context 'payable bill_payment' do
      let(:payable) { true }
      let(:bill) { create(:bill, :autopay, creator: user) }

      it 'updates the payments status' do
        expect { subject.process }.to change { bill_payment.reload.status }
          .from('pending')
          .to('processed')
      end

      it 'creates a transfer for the correct date/payment_method' do
        expect { subject.process }.to change { bill_payment.reload.transfer }
          .from(nil)
          .to(an_object_having_attributes(id: a_kind_of(Integer)))
      end

      it 'asks the parent bill to create the next payment' do
        bill_double = instance_double('Bill')
        expect(bill_double).to receive(:create_upcoming_payments)

        allow_any_instance_of(Bill).to receive(
          :create_upcoming_payments
        ) do |b|
          bill_double.create_upcoming_payments if b.id == bill.id
        end
        subject.process
      end

      context 'bill is not set to autopay' do
        let(:bill) { create(:bill, :skip_payment_creation, creator: user) }

        it 'sets the bill payment status to error' do
          expect { subject.process }.to change { bill_payment.status }
            .from('pending')
            .to('error')
        end

        it 'makes errors available' do
          subject.process
          expect(subject.errors).to contain_exactly(
            "BillPayment #{bill_payment.id} could not be processed (Bill is not autopayable)"
          )
        end
      end

      context 'limits would be exceeded' do
        let(:limit) do
          LimitRestriction.find_by(
            limited_object: account,
            limit_type: 'ach_credit'
          ).amount_in_cents
        end
        let!(:other_xfer) do
          create :transfer,
                 :ach_credit,
                 process_on: bill_payment.due_date,
                 creator: user,
                 amount_in_cents: limit
        end

        it 'sets the bill payment status to error' do
          expect { subject.process }.to change { bill_payment.status }
            .from('pending')
            .to('error')
        end

        it 'makes errors available' do
          dude_date = bill_payment.due_date.strftime('%B %-d')
          subject.process
          expect(subject.errors).to eq [
               {
                 error:
                   "This transfer will exceed your limit on #{dude_date}. Either edit the amount or move it to another day.",
                 field: 'amount_in_cents'
               },
               {
                 error:
                   "Because of your upcoming transfer on #{dude_date} it exceeds your transfer limit. Either edit the amount or move it to another day.",
                 field: 'amount_in_cents'
               }
             ]
          expect(
            bill_payment.reload.error_message
          ).to eq "This transfer will exceed your limit on #{dude_date}. Either edit the amount or move it to another day."
        end
      end
    end

    context 'tracked bill' do
      let(:payable) { false }
      let(:bill) { create(:bill, :skip_payment_creation) }

      it 'doesnt update the payments status' do
        expect { subject.process }.to_not change { bill_payment.status }
      end

      it 'asks the parent bill to create the next payment' do
        expect(bill_payment.bill).to receive(:create_upcoming_payments)
        subject.process
      end
    end
  end
end
