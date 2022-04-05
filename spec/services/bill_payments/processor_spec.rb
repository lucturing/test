require 'rails_helper'

RSpec.describe BillPayments::Processor do
  let!(:user) { create :user, :with_partner, :with_account }
  let(:partner) { user.partner }
  subject { described_class.new(bill_payment: bill_payment) }

  describe '#process' do
    let(:today) { Date.current }
    let!(:bill_payment) do
      create :bill_payment,
             account: user.main_account,
             due_date: today,
             bill: bill,
             payable: payable
    end

    context 'payable bill', :include_vault_client do
      let(:payable) { true }
      let(:bill) { create(:bill, :autopay) }

      it 'updates the payments status' do
        expect { subject.process }.to change { bill_payment.status }
          .from('pending')
          .to('payment_sent')
      end

      it 'creates a transfer for the correct date/payment_method' do
        expect { subject.process }.to change { bill_payment.reload.transfer }
          .from(nil)
          .to(an_object_having_attributes(id: a_kind_of(Integer)))
      end

      it 'asks the parent bill to create the next payment' do
        expect(bill_payment.bill).to receive(:create_upcoming_payments)
        subject.process
      end
    end

    context 'tracked bill' do
      let(:payable) { false }
      let(:bill) { create(:bill) }

      it 'updates the payments status' do
        expect { subject.process }.to change { bill_payment.status }
          .from('pending')
          .to('completed')
      end

      it 'asks the parent bill to create the next payment' do
        expect(bill_payment.bill).to receive(:create_upcoming_payments)
        subject.process
      end
    end
  end
end
