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
    let(:body) { Nokogiri.HTML(mail.body.encoded) }

    it 'renders the headers' do
      expect(mail.subject).to eq('Someone took your advice 👀')
      expect(mail.to).to eq([referrer.delivery_email])
      expect(mail.from).to eq(['concierge@askzeta.com'])
    end

    it 'renders the copy' do
      paragraphs = body.search('p').to_a.join("\n")
      expected = <<~BODY.chomp
        Hey #{referrer.first_name},
        Nice job sharing the love for Zeta💚.
        #{referred.first_name} and #{partner.first_name} just signed up using your link. You'll get paid your referral bonus once they finish setting up their account. 
        (Not to worry - your cash bonus will appear in your Zeta account within 7 days of your referral's qualifying direct deposit).
        Cheers,
        Your Zeta Concierge
        Referral Agreement
        The Zeta Joint Card and Joint Account is offered by Piermont Bank, Member FDIC. Zeta Help Inc. is a service provider of the issuing bank. All deposit accounts of the same ownership and/or vesting held at the issuing bank are combined and insured under an FDIC Certificate, up to $500,000. The Zeta Joint Debit Card, provided by Mastercard, may be used everywhere where Mastercard Debit Cards are accepted. 
      BODY

      expect(paragraphs).to eq expected
    end

    it 'renders the right links' do
      links = body.search('a').to_a
      expect(links.first.attr(:href)).to eq 'https://card.askzeta.com/overview'
      expect(links.first.text).to eq 'Invite More Friends'
      expect(
        links.second.attr(:href)
      ).to eq 'https://www.askzeta.com/referral-terms-and-conditions'
      expect(links.second.text).to eq 'Referral Agreement'
    end
  end
end
