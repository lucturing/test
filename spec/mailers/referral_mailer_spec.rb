require 'rails_helper'

RSpec.describe ReferralMailer, type: :mailer do
  describe '#converted' do
    let(:referrer) { create :user }
    let(:referred) { create :user, :with_partner }
    let(:partner) { referred.partner }
    let(:account) { create :account, owners: [referred, partner] }
    let(:link) { create :referral_link, owner: referrer }
    let(:log) do
      create :referral_log,
             referred_user: referred,
             referred_account: account,
             referral_link: link
    end
    let(:mail) { described_class.converted(recipient: referrer, log: log) }

    it 'renders the headers' do
      expect(mail.subject).to eq(
        'Zeta Joint Cards Application Review - Documentation Needed'
      )
      expect(mail.to).to eq([referrer.delivery_email])
      expect(mail.from).to eq(['concierge@askzeta.com'])
    end

    it 'renders the copy' do
      body = Nokogiri.HTML(mail.body.encoded)
      paragraphs = body.search('p').to_a.join("\n")
      expected = <<~BODY.chomp
        Hey #{referrer.first_name},
        Nice job sharing the love for Zeta💚.
        #{referred.first_name} and #{partner.first_name} just 
        signed up using your link. You’ll get paid your referral bonus once they finish 
        setting up their account. 
        (Not to worry - your cash bonus will appear in your Zeta account within 7 days of 
        your referral’s qualifying direct deposit).
        Cheers,
        Your Zeta Concierge
        Invite More Friends BUTTON
        Referral Agreement (link)
      BODY
      expect(paragraphs).to eq expected
    end
  end
end
