require 'rails_helper'

RSpec.describe ReferralMailer, type: :mailer do
  let(:referrer) { create :user }
  let(:referred) { create :user, :with_partner }
  let(:partner) { referred.partner }
  let(:account) { create :account, owners: [referred, partner] }
  let(:offer) do
    create :referral_offer,
           referred_payout_in_cents: 20_00,
           referrer_payout_in_cents: 99_00
  end
  let(:link) { create :referral_link, referral_offer: offer, owner: referrer }
  let(:log) do
    create :referral_log,
           referred_user: referred,
           referred_account: account,
           referral_link: link
  end
  describe '#converted' do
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

  describe '#referrer_converted_full' do
    let(:mail) do
      described_class.referrer_converted_full(recipient: referrer, log: log)
    end
    let(:body) { Nokogiri.HTML(mail.body.encoded) }

    it 'renders the headers' do
      expect(mail.subject).to eq('Cha-Ching: Referral Bonus Time')
      expect(mail.to).to eq([referrer.delivery_email])
      expect(mail.from).to eq(['concierge@askzeta.com'])
    end

    it 'renders the copy' do
      paragraphs = body.search('p').to_a.join("\n")
      expected = <<~BODY.chomp
        Hey #{referrer.first_name},
        Woohoo 🙌 #{referred.first_name} and #{partner.first_name} are now set up on Zeta. Nice job.
        Not only have you hooked up your friends with a better way to manage their money, but you also earned some extra cash. That's a win-win!
        Look for $99 to be deposited into your account within the next week 💵 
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
      expect(links.first.text).to eq 'Earn More Cash'
      expect(
        links.second.attr(:href)
      ).to eq 'https://www.askzeta.com/referral-terms-and-conditions'
      expect(links.second.text).to eq 'Referral Agreement'
    end
  end

  describe '#referred_converted_full' do
    let(:mail) do
      described_class.referred_converted_full(recipient: referred, log: log)
    end
    let(:body) { Nokogiri.HTML(mail.body.encoded) }

    it 'renders the headers' do
      expect(mail.subject).to eq('Cha-Ching: $20 Bonus Earned')
      expect(mail.to).to eq([referred.delivery_email])
      expect(mail.from).to eq(['concierge@askzeta.com'])
    end

    it 'renders the copy' do
      paragraphs = body.search('p').to_a.join("\n")
      expected = <<~BODY.chomp
        Hey #{referred.first_name},
        Congratulations. We just deposited a $20 bonus into your Zeta account. Woohoo 🙌
        We're so glad #{referrer.first_name} referred you and hope you and #{referred.partner.first_name} continue to enjoy Zeta.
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
      expect(links.first.text).to eq 'Invite Friends'
      expect(
        links.second.attr(:href)
      ).to eq 'https://www.askzeta.com/referral-terms-and-conditions'
      expect(links.second.text).to eq 'Referral Agreement'
    end
  end
end
