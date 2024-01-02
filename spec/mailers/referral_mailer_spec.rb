require 'rails_helper'

RSpec.describe ReferralMailer, type: :mailer do
  let(:referrer) { create :user }
  let(:referred) { create :user, :with_partner }
  let(:partner) { referred.onboarding_partner }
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
  let(:paragraphs) do
    body.search('#body-content p').to_a.map(&:text).map(&:strip).join("\n")
  end

  describe '#converted' do
    let(:mail) { described_class.converted(recipient: referrer, log: log) }
    let(:body) { Nokogiri.HTML(mail.body.encoded) }

    it 'renders the email' do
      expect(mail.body).to_not eq ''
    end

    it 'renders the headers' do
      expect(mail.subject).to eq('Your referral was a success!')
      expect(mail.to).to eq([referrer.email])
      expect(mail.from).to eq(['concierge@askzeta.com'])
    end

    it 'renders the copy' do
      expected = <<~BODY.chomp
        #{referrer.first_name}, #{referred.first_name} and #{partner.first_name} just signed up for Zeta using your referral link! You'll get paid your referral bonus once they finish setting up their account.
        A quick note: your cash bonus will appear in your Zeta account within 7 days of your referral's qualifying direct deposit.
        Cheers,Your Zeta Concierge
        Here's a handy link to our Referral Agreement
      BODY

      expect(paragraphs).to eq expected
    end

    it 'renders the right links' do
      links = body.search('a').to_a

      # expect(links.first.attr(:href)).to eq 'https://card.askzeta.com/overview'
      expect(links.first.text.strip).to eq 'Refer someone else'
      expect(
        links.second.attr(:href)
      ).to eq 'https://www.askzeta.com/referral-terms-and-conditions'
      expect(links.second.text).to eq 'Referral Agreement'
    end

    context 'referral link is not default' do
      let(:offer) do
        create :referral_offer,
               code: ReferralOffer::SOLO_PASS,
               referred_payout_in_cents: 20_00,
               referrer_payout_in_cents: 99_00
      end

      it 'does not render the email' do
        # Instance of ActionMailer::Base::NullMail
        expect(mail.body).to eq ''
      end
    end
  end

  describe '#referrer_converted_full' do
    let(:mail) do
      described_class.referrer_converted_full(recipient: referrer, log: log)
    end
    let(:body) { Nokogiri.HTML(mail.body.encoded) }

    it 'renders the headers' do
      expect(mail.subject).to eq('Cha-Ching: $99 Time')
      expect(mail.to).to eq([referrer.email])
      expect(mail.from).to eq(['concierge@askzeta.com'])
    end

    it 'renders the copy' do
      expected = <<~BODY.chomp
        Nice job! #{referred.first_name} and #{partner.first_name} are now set up on Zeta. Not only have you hooked them up with a better way to manage their money, but you also earned some extra cash - win-win!
        Look for $99 to be deposited into your account within the next week 💵
        Cheers, Your Zeta Concierge
        P.S. Want to share the love and earn extra cash? Give $25 and get $25 when you refer someone. Your unique referral link is #{link.share_url}. See terms and conditions here.
      BODY
      expect(paragraphs).to eq expected
    end

    it 'renders the right links' do
      links = body.search('a').to_a

      expect(links.first.attr(:href)).to eq link.share_url
      expect(links.first.text.strip).to eq link.share_url
      expect(
        links.second.attr(:href)
      ).to eq 'https://www.askzeta.com/referral-terms-and-conditions'
      expect(links.second.text).to eq 'here'
    end
    context 'referral link is not default' do
      let(:offer) do
        create :referral_offer,
               code: ReferralOffer::SOLO_PASS,
               referred_payout_in_cents: 20_00,
               referrer_payout_in_cents: 99_00
      end

      it 'does not render the email' do
        # Instance of ActionMailer::Base::NullMail
        expect(mail.body).to eq ''
      end
    end
  end

  describe '#referred_converted_full' do
    let(:mail) do
      described_class.referred_converted_full(recipient: referred, log: log)
    end
    let(:body) { Nokogiri.HTML(mail.body.encoded) }

    it 'renders the headers' do
      expect(mail.subject).to eq('Cha-Ching: $20 Bonus Earned')
      expect(mail.to).to eq([referred.email])
      expect(mail.from).to eq(['concierge@askzeta.com'])
    end

    it 'renders the copy' do
      expected = <<~BODY.chomp
        Congratulations, you've met the terms of our referral program so we'll be depositing a $20 bonus into your Zeta account! We're so glad #{referrer.first_name} referred you and hope you and #{referred.onboarding_partner.first_name} continue to enjoy Zeta.
        If you have any questions for us, feel free to contact us in the Zeta app.
        Cheers, Your Zeta Concierge
      BODY
      expect(paragraphs).to eq expected
    end
  end
end
