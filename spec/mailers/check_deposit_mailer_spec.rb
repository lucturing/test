require 'rails_helper'

RSpec.describe CheckDepositMailer, type: :mailer do
  let!(:user) { create :user, :with_partner, :with_account }
  let(:partner) { user.onboarding_partner }
  let(:account) { user.accounts.last }
  let!(:deposit) do
    create :check_deposit,
           account: account,
           creator: user,
           to: account,
           amount_in_cents: 25_25
  end

  let(:body) { Nokogiri.HTML(mail.body.encoded) }
  let(:paragraphs) do
    body.search('#body-content p').to_a.map(&:text).map(&:strip).join("\n")
  end

  let!(:team) { account.team.tap { |team| team.update(name: 'Chomperoni') } }

  describe '#submitted' do
    let(:mail) { described_class.submitted(user: user, check_deposit: deposit) }

    it 'renders the headers' do
      expect(mail.subject).to eq('Your check was submitted')
      expect(mail.to).to eq([user.email])
      expect(mail.from).to eq(['concierge@askzeta.com'])
    end

    it 'renders the copy' do
      expected = <<~TEXT.chomp
        Your $25.25 check deposit to Team Chomperoni was submitted. Please don't destroy the check yet as it can take 5 business days to process. Click below to view the check.
        If you have any questions or need assistance, message us in-app.
        Cheers,Your Zeta Concierge
      TEXT

      expect(paragraphs).to eq(expected)
    end

    context 'deposit was created by partner and is to a subaccount' do
      let(:goal) { create :goal, account: account, nickname: 'Coping with AI' }
      let!(:deposit) do
        create :check_deposit,
               account: account,
               creator: user,
               to: goal,
               amount_in_cents: 25_25
      end
      let(:mail) do
        described_class.submitted(user: partner, check_deposit: deposit)
      end
      let(:possessive_name) { user.first_name.possessive }

      it 'renders the headers' do
        expect(mail.subject).to eq(
          "#{possessive_name.capitalize} check was submitted"
        )
        expect(mail.to).to eq([partner.email])
        expect(mail.from).to eq(['concierge@askzeta.com'])
      end

      it 'renders the copy' do
        expected = <<~TEXT.chomp
          #{possessive_name} $25.25 check deposit to your Coping with AI goal was submitted. Please don't destroy the check yet as it can take 5 business days to process. Click below to view the check.
          If you have any questions or need assistance, message us in-app.
          Cheers,Your Zeta Concierge
        TEXT
        expect(paragraphs).to eq(expected)
      end
    end
  end
end
