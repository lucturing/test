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

  describe 'added_to_wallet' do
    let(:mail) do
      CardMailer.added_to_wallet(
        user: user,
        digital_wallet_token: digital_wallet_token
      )
    end
    let(:title) do
      body.search('#body-content h1').to_a.map(&:text).map(&:strip).join("\n")
    end

    context 'physical joint card to apple pay' do
      let(:card) do
        create(:card, account: account, user: user, last_four: 1234)
      end

      let(:digital_wallet_token) do
        create(:digital_wallet_token, :apple_pay, card: card)
      end
      it 'renders the headers' do
        expect(mail.subject).to eq(
          'Your Joint Zeta card was successfully added to Apple Pay.'
        )
        expect(mail.to).to eq([user.email])
        expect(mail.from).to eq(['concierge@askzeta.com'])
      end

      it 'renders the body' do
        expected = <<~BODY.chomp
        Your physical Joint Zeta card ending in 1234 was successfully added to Apple Pay.
        Cheers,Your Zeta Concierge
        BODY

        expect(title).to match('You can start using your card with Apple Pay.')
        expect(paragraphs).to match(expected)
      end

      it 'renders the CTA' do
        expect(body).to contain_link(
          path: "/cards?id=#{card.id}",
          title: 'Manage cards in Zeta'
        )
      end
    end

    context 'virtual personal card to google pay' do
      let(:card) do
        create(
          :card,
          :virtual,
          account: create(:account, :individual, owners: [user]),
          user: user,
          last_four: 5678
        )
      end
      let(:digital_wallet_token) do
        create(:digital_wallet_token, :google_pay, card: card)
      end

      it 'renders the headers' do
        expect(mail.subject).to eq(
          'Your Personal Zeta card was successfully added to Google Pay.'
        )
        expect(mail.to).to eq([user.email])
        expect(mail.from).to eq(['concierge@askzeta.com'])
      end

      it 'renders the body' do
        expected = <<~BODY.chomp
        Your virtual Personal Zeta card ending in 5678 was successfully added to Google Pay.
        Cheers,Your Zeta Concierge
        BODY

        expect(title).to match('You can start using your card with Google Pay.')
        expect(paragraphs).to match(expected)
      end

      it 'renders the CTA' do
        expect(body).to contain_link(
          path: "/cards?id=#{card.id}",
          title: 'Manage cards in Zeta'
        )
      end
    end
  end
end
