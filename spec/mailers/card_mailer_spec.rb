require 'rails_helper'

RSpec.describe CardMailer, type: :mailer do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:body) { Nokogiri.HTML(mail.body.encoded) }
  let(:paragraphs) do
    body.search('#body-content p').to_a.map(&:text).map(&:strip).join("\n")
  end

  describe 'sent' do
    let(:mail) { CardMailer.sent(user: user, account: account) }

    it 'renders the headers' do
      expect(mail.subject).to eq('Your Zeta Joint Card is on its way!')
      expect(mail.to).to eq([user.email])
      expect(mail.from).to eq(['concierge@askzeta.com'])
    end

    it 'renders the body' do
      expected = <<~BODY.chomp
        Your Zeta Joint Card has been shipped to the address below. Expect it to arrive within the next 7-14 business days.#{user.cards_delivery_address_obj.street_address_1}, #{user.cards_delivery_address_obj.street_address_2}#{user.cards_delivery_address_obj.city},#{user.cards_delivery_address_obj.state}#{user.cards_delivery_address_obj.zipcode}
        If this isn't the right address, change your mailing address using the Zeta app.
        Cheers,Your Zeta Concierge
      BODY

      expect(paragraphs).to match(expected)
    end

    it 'renders the CTA' do
      expect(body).to contain_link(
        path: '/update_address',
        title: 'Change address'
      )
    end
  end
end
