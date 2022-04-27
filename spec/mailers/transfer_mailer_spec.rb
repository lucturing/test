require 'rails_helper'

RSpec.describe TransferMailer, type: :mailer do
  let(:user) { create :user, :with_account }
  let(:account) { user.accounts.first }
  let(:body) { Nokogiri.HTML(mail.body.encoded) }
  let(:paragraphs) { body.search('p').to_a.map(&:text).map(&:strip).join("\n") }
  let(:details) do
    ->(xfer) do
      payment = Payment.new(payment: xfer)
      <<~COPY.gsub("\n", '').squish
        Amount: $#{'%.2f' % (payment.amount_in_cents / 100.0)}
        To: #{payment.to_name}
        From: Available to Spend
        Type: ACH
        Memo: Send Date: #{payment.send_date.strftime('%m/%d/%Y')}
        Est arrival date: #{payment.estimated_arrival_dates.from&.strftime('%m/%d/%Y')}—#{payment.estimated_arrival_dates.to&.strftime('%m/%d/%Y')}
        Frequency: #{payment.frequency.humanize.capitalize}
      COPY
    end
  end

  describe '#reminder' do
    let(:bill) { bill_payment.bill }
    let(:bill_payment) do
      create :bill_payment,
             account: account,
             bill:
               create(
                 :bill,
                 :autopay,
                 :skip_payment_creation,
                 frequency: :weekly,
                 creator: user,
                 name: "Bob's Burglars"
               ),
             amount_in_cents: 2500,
             context: PaySomeone::Query::BILL_CONTEXT
    end
    let!(:transfer) do
      create :transfer,
             :ach_credit,
             :paysomeone,
             amount_in_cents: 2500,
             source: bill_payment,
             from: account,
             to: bill.counterparty
    end
    let(:mail) { described_class.reminder(transfers: transfers, user: user) }

    context 'one payment' do
      let(:transfers) { [Payment.new(payment: bill_payment.reload.transfer)] }
      it 'renders the headers' do
        expect(mail).to have_attributes(
          subject: 'Reminder: Your scheduled payment will process tomorrow',
          to: [user.delivery_email],
          from: ['concierge@askzeta.com']
        )
      end

      it 'renders the copy' do
        transfer_copy = details[transfer]

        expected = <<~BODY.chomp
        Hi #{user.first_name},
        This is a reminder that your scheduled recurring payment will be sent to the recipient tomorrow.
        #{transfer_copy}
        To view or cancel your payment, log in to the app.
        Cheers, Zeta Concierge
        BODY
        expect(paragraphs).to eq expected
      end
    end

    context 'multiple payments' do
      let(:other_bill) { bill_payment.bill }
      let(:other_bill_payment) do
        create :bill_payment,
               account: account,
               bill:
                 create(
                   :bill,
                   :autopay,
                   :skip_payment_creation,
                   creator: user,
                   name: "Bob's Burglars"
                 ),
               amount_in_cents: 2500,
               context: PaySomeone::Query::BILL_CONTEXT
      end
      let!(:other_transfer) do
        create :transfer,
               :check,
               :paysomeone,
               amount_in_cents: 2500,
               source: other_bill_payment,
               from: account,
               to: other_bill.counterparty
      end

      let(:transfers) do
        [
          Payment.new(payment: bill_payment.reload.transfer),
          Payment.new(payment: other_bill_payment.reload.transfer)
        ]
      end

      it 'renders the headers' do
        expect(mail).to have_attributes(
          subject: 'Reminder: Your scheduled payments will process tomorrow',
          to: [user.delivery_email],
          from: ['concierge@askzeta.com']
        )
      end

      it 'renders the copy' do
        expected = <<~BODY.chomp
          Hi #{user.first_name},
          This is a reminder that your scheduled recurring payments will be sent to the recipient tomorrow.
          #{details[transfer]}
          #{details[other_transfer]}
          To view or cancel your payment, log in to the app.
          Cheers, Zeta Concierge
        BODY
        expect(paragraphs).to eq expected
      end
    end
  end
end
