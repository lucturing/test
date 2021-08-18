require 'rails_helper'

RSpec.describe BillPayments::Processor do
  let!(:user) { create :user, :with_partner, :with_account }
  let(:partner) { user.partner }
  subject { described_class.new(bill_payment: bill_payment) }

  describe '#process' do
    let(:today) { Date.current }
    let!(:bill_payment) do
      create :bill_payment,
             :check,
             account: user.main_account,
             creator: user,
             send_date: today
    end

    it 'does not adds the payment to a payment digest' do
      expect { subject.process }.to_not change { PaymentDigestObject.count }
    end

    context 'for paysomeone' do
      let!(:bill_payment) do
        create :bill_payment,
               :check,
               account: user.main_account,
               creator: user,
               send_date: today,
               context: PaySomeone::Query::BILL_CONTEXT
      end

      it 'adds the payment to the digest for both users' do
        expect { subject.process }.to change {
            [
              user
                .payment_digests
                .find_by(process_date: today)
                &.payments
                &.map(&:to_h),
              partner
                .payment_digests
                .find_by(process_date: today)
                &.payments
                &.map(&:to_h)
            ]
          }
          .from([nil, nil])
          .to(
            [
              [Payment.new(payment: bill_payment).to_h],
              [Payment.new(payment: bill_payment).to_h]
            ]
          )
      end
    end
  end
end
