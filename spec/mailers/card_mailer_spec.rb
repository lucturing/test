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
          'Your Joint Zeta card has been added to a new digital wallet'
        )
        expect(mail.to).to eq([user.email])
        expect(mail.from).to eq(['concierge@askzeta.com'])
      end

      it 'renders the body' do
        expected = <<~BODY.chomp
        Your physical Joint Zeta card has been successfully added to a digital wallet:
        Wallet provider: Apple Pay
        Last 4 digits of card: 1234
        Added on: #{digital_wallet_token.external_updated_at.in_time_zone('America/New_York').strftime('%b %-d, %Y at %l:%M %p %Z')}
        If you don't recognize this activity, please contact your Concierge as soon as possible so we can suspend your card immediately to avoid any unauthorized usage.
        If you recognize this activity, no action is needed on your part. You can manage wallet access in the Zeta app as needed.
        Cheers,Your Zeta Concierge
        P.S. Want additional virtual cards and controls? Sign up for Zeta+ here.
        BODY

        expect(title).to match('Card added to your digital wallet')
        expect(paragraphs).to match(expected)
      end

      it 'renders the CTA' do
        expect(body).to contain_link(
          path: "/cards?id=#{card.id}",
          title: 'Manage card'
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
          'Your Personal Zeta card has been added to a new digital wallet'
        )
        expect(mail.to).to eq([user.email])
        expect(mail.from).to eq(['concierge@askzeta.com'])
      end

      it 'renders the body' do
        expected = <<~BODY.chomp
        Your virtual Personal Zeta card has been successfully added to a digital wallet:
        Wallet provider: Google Pay
        Last 4 digits of card: 5678
        Added on: #{digital_wallet_token.external_updated_at.in_time_zone('America/New_York').strftime('%b %-d, %Y at %l:%M %p %Z')}
        If you don't recognize this activity, please contact your Concierge as soon as possible so we can suspend your card immediately to avoid any unauthorized usage.
        If you recognize this activity, no action is needed on your part. You can manage wallet access in the Zeta app as needed.
        Cheers,Your Zeta Concierge
        P.S. Want additional virtual cards and controls? Sign up for Zeta+ here.
        BODY

        expect(title).to match('Card added to your digital wallet')
        expect(paragraphs).to match(expected)
      end

      it 'renders the CTA' do
        expect(body).to contain_link(
          path: "/cards?id=#{card.id}",
          title: 'Manage card'
        )
      end
    end
  end
end
