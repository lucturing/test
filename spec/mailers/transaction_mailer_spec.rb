require 'rails_helper'

RSpec.describe TransactionMailer, type: :mailer do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:tx) do
    create(:tran, :posted_card, :refund, card: card, account: account)
  end
  let(:card) { create :card, account: account, user: user }
  let(:body) { Nokogiri.HTML(mail.body.encoded) }
  let(:paragraphs) do
    body.search('#body-content p').to_a.map(&:text).map(&:strip).join("\n")
  end

  describe 'refund' do
    let(:mail) { described_class.refund(user: user, transaction: tx) }

    it 'renders the headers' do
      expect(mail.subject).to eq('You received a refund')
      expect(mail.to).to eq([user.email])
      expect(mail.from).to eq(['concierge@askzeta.com'])
    end

    it 'renders the body' do
      expected = <<~BODY.chomp
      Here are the details of your refund:
      Merchant: #{tx.name}
      Amount: $#{format('%.2f', tx.amount_in_cents.abs / 100.0)}
      Date: #{tx.occurred_at.strftime('%B %d, %Y')}
      Card: #{user.first_name.possessive} Physical Card
      Have questions? Reach out to your Concierge in-app.
      Cheers,
      Your Zeta Concierge
      BODY

      expect(paragraphs).to match(expected)
    end

    it 'renders the CTA' do
      expect(body).to contain_link(
        path: '/messages',
        title: 'Message Concierge'
      )
    end
  end
end
