require 'rails_helper'

RSpec.describe AccountApplicationMailer, type: :mailer do
  describe '#approved' do
    let(:user) { create :user, :with_partner, :with_account }
    let!(:team) do
      create :team, members: [user, user.partner], accounts: user.accounts
    end
    let(:account) { user.accounts.first.reload }
    let(:mail) { described_class.approved(user, account: account) }
    let(:body) { Nokogiri.HTML(mail.body.encoded) }
    let(:paragraph_copy) do
      body.search('p').to_a.map(&:text).map(&:strip).join("\n")
    end

    it 'renders the headers' do
      expect(mail.subject).to eq("You're Approved - Welcome to Zeta")
      expect(mail.to).to eq([user.delivery_email])
      expect(mail.from).to eq(['hello@askzeta.com'])
    end

    it 'renders the copy' do
      expected = <<~BODY.chomp
      Welcome to Zeta!#{user.partner.first_name} just joined Team #{team.name} which means you've successfully opened your Zeta Joint Account. This is a big milestone so take a minute to celebrate. 🎉 We're thrilled to come aboard as your team's new joint bank account! Our goal is to streamline and simplify your financial lives. Ready to take the plunge together? Start by funding your Zeta Joint Account. Once you do, both you and #{user.partner.first_name} will get your own physical and virtual debit cards. You'll be able to start spending, tracking, saving and way more... The possibilities are endless! Congratulations! Aditi, CEO of Zeta PS. Stay on the lookout for a message from your very own Zeta Concierge! They will be here for anything you need - whether it's help with your account, an answer to a question or just a random chat about the weather - and will always have your back.
    BODY
      expect(paragraph_copy.strip).to eq expected
    end

    context 'when account is from a referral' do
      let!(:referral_log) do
        create :referral_log,
               referred_account: account,
               referred_payout_in_cents: 17_00
      end
      let(:referrer) { referral_log.referral_link.owner }

      it 'adds an additional line' do
        expect(paragraph_copy).to include(
          "Don't forget to set up your direct deposit to claim your $17 bonus from #{referrer.first_name}!"
        )
      end
    end
  end
end
