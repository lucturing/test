require 'rails_helper'

RSpec.describe ZetaPayMailer, type: :mailer do
  let(:payer) { create :user, :with_account }
  let(:payee) { create :user, :with_account }
  let(:account) { payee.accounts.first }
  let(:transfer) do
    create :transfer, account: account, notes: 'Be careful what you wish for'
  end
  let(:tx) { create :tran, transfer: transfer, amount_in_cents: 666 }
  let(:mail) do
    described_class.received(payee: payee, payer: payer, transaction: tx)
  end

  let(:body) { Nokogiri.HTML(mail.body.encoded) }
  let(:paragraphs) do
    body.search('#body-content p').to_a.map(&:text).map(&:strip).join("\n")
  end

  describe '#received' do
    it 'renders the headers' do
      expect(mail).to have_attributes(
        subject: "#{payer.name} paid you $6.66 on Zeta",
        to: [payee.email],
        from: ['concierge@askzeta.com']
      )
    end

    it 'renders the body' do
      expected = <<~BODY.chomp
        Hey #{payee.first_name},
        #{payer.first_name} has sent you money using Zeta Pay, our convenient and secure payment service. Your funds have been deposited into your personal account instantly. Here are the details:
        Date: #{Date.current.to_date.strftime('%b %-d, %Y')}Amount: $6.66Regarding: #{tx.transfer.notes}
        If you have any questions about this payment, contact your Zeta Concierge or #{payer.name} directly.
        Cheers,
        The Zeta Team
      BODY
      expect(paragraphs).to eq expected
    end
  end
end
