require 'rails_helper'

RSpec.describe TransferMailer, type: :mailer do
  let(:user) { create :user, :with_account }
  let(:account) { user.accounts.first }
  let(:body) { Nokogiri.HTML(mail.body.encoded) }
  let(:paragraphs) do
    body.search('#body-content p').to_a.map(&:text).map(&:strip).join(" \n")
  end
  let(:details) do
    ->(xfer) do
      payment = Payment.new(payment: xfer)
      <<~COPY.gsub("\n", '').squish
        Amount: $#{'%.2f' % (payment.amount_in_cents / 100.0)}
        To: #{payment.to_name}
        From: Available to Spend
        Type: #{payment.type}
        Memo: Send Date: #{payment.send_date.strftime('%m/%d/%Y')}
        Est arrival date: #{payment.estimated_arrival_dates.from&.strftime('%m/%d/%Y')}—#{payment.estimated_arrival_dates.to&.strftime('%m/%d/%Y')}
      COPY
    end
  end

  describe '#counterparty_notification' do
    let(:bill) do
      create :bill,
             :autopay,
             :skip_payment_creation,
             frequency: :weekly,
             creator: user,
             name: "Bob's Burglars",
             counterparty: counterparty
    end
    let(:bill_payment) do
      create :bill_payment,
             account: account,
             bill: bill,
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
             to: counterparty,
             creator: user
    end
    let(:mail) { described_class.counterparty_notification(transfer: transfer) }

    context 'check' do
      let(:counterparty) do
        create :counterparty, :check, creator: user, email: 'bob@burg.er'
      end
      it 'renders the headers' do
        expect(mail).to have_attributes(
          subject: "Payment from #{user.name}",
          to: [counterparty.email],
          from: ['support@askzeta.com']
        )
      end

      it 'renders the copy' do
        expected = <<~BODY.squish
        We will be sending you a check on behalf of a Zeta member.
        To: #{counterparty.name}
        From: #{user.name}
        Amount: $25.00
        If you have any questions about this payment, please reply to 
        this email or contact #{user.first_name} directly.
        Cheers,
        #{user.name} via Zeta
        Zeta is a financial institution focused on helping families thrive.
        You can learn more about us at www.askzeta.com
        BODY

        expect(paragraphs.squish).to eq expected
      end
    end

    context 'wire' do
      let(:counterparty) do
        create :counterparty, :wire, creator: user, email: 'bob@burg.er'
      end

      before { transfer.update(notes: 'I have notes') }

      it 'renders the headers' do
        expect(mail).to have_attributes(
          subject: "Payment from #{user.name}",
          to: [counterparty.email],
          from: ['support@askzeta.com']
        )
      end

      it 'renders the copy' do
        expected = <<~BODY.squish
        We will be sending you a wire on behalf of a Zeta member.
        To: #{counterparty.name}
        From: #{user.name}
        Amount: $25.00
        Regarding: I have notes
        If you have any questions about this payment, please reply to 
        this email or contact #{user.first_name} directly.
        Cheers,
        #{user.name} via Zeta
        Zeta is a financial institution focused on helping families thrive.
        You can learn more about us at www.askzeta.com
        BODY

        expect(paragraphs.squish).to eq expected
      end

      it 'renders the memo if provided' do
        transfer.update!(memo: 'Hi mom!')
        expect(paragraphs.squish).to include('Regarding: Hi mom!')
      end
    end

    context 'ACH' do
      let(:counterparty) do
        create :counterparty, :ach, creator: user, email: 'bob@burg.er'
      end

      it 'renders the headers' do
        expect(mail).to have_attributes(
          subject: "Payment from #{user.name}",
          to: [counterparty.email],
          from: ['support@askzeta.com']
        )
      end

      it 'renders the copy' do
        expected = <<~BODY.squish
        We will be sending you a transfer on behalf of a Zeta member.
        To: #{counterparty.name}
        From: #{user.name}
        Amount: $25.00
        If you have any questions about this payment, please reply to 
        this email or contact #{user.first_name} directly.
        Cheers,
        #{user.name} via Zeta
        Zeta is a financial institution focused on helping families thrive.
        You can learn more about us at www.askzeta.com
        BODY

        expect(paragraphs.squish).to eq expected
      end

      it 'renders the notes if present' do
        transfer.update(notes: 'Hi mom!')
        expect(paragraphs.squish).to include('Regarding: Hi mom!')
      end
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
      let(:transfers) { [bill_payment.reload.transfer] }
      it 'renders the headers' do
        expect(mail).to have_attributes(
          subject: 'Reminder: Your scheduled payment will process tomorrow',
          to: [user.email],
          from: ['concierge@askzeta.com']
        )
      end

      it 'renders the copy' do
        transfer_copy = details[transfer]

        expected = <<~BODY.squish
        Heads up, you have an upcoming payment. Below you can find more information:
        #{transfer_copy}
        Have questions about these payments? Reach out to your Concierge in-app.
        Cheers,Your Zeta Concierge
        Estimated arrival dates are a best guess calculation and can vary depending 
        on the receiving institution. Please don't rely on these dates.
        BODY

        expect(paragraphs.squish).to eq expected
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
        [bill_payment.reload.transfer, other_bill_payment.reload.transfer]
      end

      it 'renders the headers' do
        expect(mail).to have_attributes(
          subject: 'Reminder: Your scheduled payments will process tomorrow',
          to: [user.email],
          from: ['concierge@askzeta.com']
        )
      end

      it 'renders the copy' do
        expected = <<~BODY.squish
        Heads up, you have a few upcoming payments. Below you can find more information:
        #{details[transfer]}
        #{details[other_transfer]}
        Have questions about these payments? Reach out to your Concierge in-app.
        Cheers,Your Zeta Concierge
        Estimated arrival dates are a best guess calculation and can vary depending 
        on the receiving institution. Please don't rely on these dates.
        BODY

        expect(paragraphs.squish).to eq expected
      end
    end
  end
end
