require 'rails_helper'

RSpec.describe CheckDepositMailer, type: :mailer do
  let!(:user) { create :user, :with_partner, :with_account }
  let(:partner) { user.onboarding_partner }
  let(:account) { user.accounts.last }
  let!(:deposit) do
    create :check_deposit,
           account: account,
           creator: user,
           amount_in_cents: 25_25
  end

  let(:body) { Nokogiri.HTML(mail.body.encoded) }
  let(:paragraphs) do
    body.search('#body-content p').to_a.map(&:text).map(&:strip).join("\n")
  end

  describe '#pending' do
    let(:mail) { described_class.pending(user: user, check_deposit: deposit) }

    it 'renders the headers' do
      expect(mail.subject).to eq('We received your check')
      expect(mail.to).to eq([user.email])
      expect(mail.from).to eq(['concierge@askzeta.com'])
    end

    it 'renders the copy' do
      expected =
        [
          "Hi #{user.first_name},",
          "We received your $25.25 check and we'll keep you posted on its status. Don't destroy the check; it can take 5 business days to process.",
          'Click below to view the check. If you have any questions or need assistance, send us a message.',
          'Your Zeta Concierge'
        ].join("\n")
      expect(paragraphs).to eq(expected)
    end

    context 'deposit was created by partner' do
      let(:mail) do
        described_class.pending(user: partner, check_deposit: deposit)
      end
      let(:possessive_name) { user.first_name.possessive }

      it 'renders the headers' do
        expect(mail.subject).to eq("We received #{possessive_name} check")
        expect(mail.to).to eq([partner.email])
        expect(mail.from).to eq(['concierge@askzeta.com'])
      end

      it 'renders the copy' do
        expected =
          [
            "Hi #{partner.first_name},",
            "We received #{possessive_name} $25.25 check and we'll keep you posted on its status. Don't destroy the check; it can take 5 business days to process.",
            'Click below to view the check. If you have any questions or need assistance, send us a message.',
            'Your Zeta Concierge'
          ].join("\n")
        expect(paragraphs).to eq(expected)
      end
    end
  end
end
