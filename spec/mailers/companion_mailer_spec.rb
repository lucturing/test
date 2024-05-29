require 'rails_helper'

RSpec.describe CompanionMailer, type: :mailer do
  let(:account) { create :account }
  let(:user) { account.users.first }
  let(:companion) do
    create :companion,
           first_name: 'Tony',
           last_name: 'Bologna',
           host_user: user,
           mailing_street_address_1: '123 Main St',
           mailing_street_address_2: 'Apt 1',
           mailing_city: 'San Francisco',
           mailing_state: 'CA',
           mailing_zipcode: '94105',
           account: account
  end

  let(:body) { Nokogiri.HTML(mail.body.encoded) }
  let(:paragraphs) do
    body.search('#body-content p').to_a.map(&:text).map(&:strip).join("\n")
  end
  let!(:referral) { create(:referral_link, owner: user) }

  describe '#companion_added' do
    let(:mail) do
      described_class.companion_added(
        user: user,
        account: account,
        companion: companion
      )
    end

    it 'renders the headers' do
      expect(mail).to have_attributes(
        subject: 'New Companion added to your Zeta Account',
        to: [user.email],
        from: ['concierge@askzeta.com']
      )
    end

    it 'renders the body' do
      expected = <<~BODY.chomp
        #{companion.first_name} was invited to your #{account.team.name} account. You can view them from your account settings.
        Have questions about this invite? Reach out to your Concierge in-app.
        Cheers,Your Zeta Concierge
        Please do not reply to this email with your personal information
        P.S. Want to share the love and earn extra cash? Give $25 and get $25 when you refer someone. Your unique referral link is #{user.referral_share_link}. See terms and conditions here.
      BODY
      expect(paragraphs).to eq expected
    end

    it 'contains a link to the account settings' do
      expect(body).to contain_link(
        path: "manage_account?id=#{account.id}",
        title: 'View member'
      )
    end
  end

  describe '#card_issued' do
    let(:mail) do
      described_class.card_issued(
        user: user,
        account: account,
        companion: companion
      )
    end

    it 'renders the headers' do
      expect(mail).to have_attributes(
        subject:
          "#{companion.first_name.possessive} Companion card is on the way!",
        to: [user.email],
        from: ['concierge@askzeta.com']
      )
    end

    it 'renders the body' do
      expected = <<~BODY.chomp
        Tony's Zeta Companion Card has been shipped to the address below. Expect it to arrive within the next 7-14 business days.
        123 Main St, Apt 1San Francisco, CA 94105
        If this isn't the right address, change your mailing address using the Zeta app.
        Cheers,Your Zeta Concierge
      BODY
      expect(paragraphs).to eq expected
    end

    it 'contains a link to the account settings' do
      expect(body).to contain_link(path: 'messages', title: 'Message Concierge')
    end
  end

  describe '#card_added_to_wallet' do
    let(:card) { create(:card, account: account, user: user, last_four: 1234) }

    let(:digital_wallet_token) do
      create(:digital_wallet_token, :apple_pay, card: card)
    end
    let(:mail) do
      described_class.card_added_to_wallet(
        user: user,
        card: card,
        digital_wallet_token: digital_wallet_token
      )
    end

    it 'renders the headers' do
      expect(mail).to have_attributes(
        subject: 'Companion card has been added to a new digital wallet',
        to: [user.email],
        from: ['concierge@askzeta.com']
      )
    end

    it 'renders the body' do
      expected = <<~BODY.chomp
      Your Companion Zeta card was successfully added to a digital wallet:
      Wallet provider: Apple Pay
      Last 4 digits of card: 1234
      Added on: #{digital_wallet_token.external_updated_at.in_time_zone('America/New_York').strftime('%b %-d, %Y at %l:%M %p %Z')}
      If you don't recognize this activity, please contact your Concierge as soon as possible so we can suspend your card immediately to avoid any unauthorized usage.
      If you recognize this activity, no action is needed on your part. You can manage wallet access in the Zeta app as needed.
      Cheers,Your Zeta Concierge
      BODY
      expect(paragraphs).to eq expected
    end

    it 'contains a link to the account settings' do
      expect(body).to contain_link(path: 'cards', title: 'Manage card')
    end
  end
end
