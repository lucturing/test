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
             creator: user,
             send_date: today,
             bill: create(:bill)
    end

    it 'updates the payments status' do
      expect { subject.process }.to change { bill_payment.tp_status }
        .from(nil)
        .to('sent')
    end

    it 'asks the parent bill to create the next payment' do
      expect(bill_payment.bill).to receive(:create_upcoming_payments)
      subject.process
    end
  end
end
