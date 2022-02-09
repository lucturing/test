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
      expect(mail.subject).to eq(
        'Meet your new Zeta Joint Card & Joint Account'
      )
      expect(mail.to).to eq([user.delivery_email])
      expect(mail.from).to eq(['hello@askzeta.com'])
    end

    it 'renders the copy' do
      expect(paragraph_copy).to eq <<~BODY.chomp
        Welcome to Zeta!#{user.partner.first_name} just joined Team #{team.name} which means you've successfully opened your Zeta Joint Account. This is a big milestone so take a minute to celebrate. 🎉 We're thrilled to come aboard as your team's new joint card and bank account! Zeta's goal is to streamline and simplify your financial lives. Now that we're getting seriously acquainted, here's what you can expect from Zeta Joint Card and Joint Account:
        ➜ ZETA JOINT MASTERCARD DEBIT CARD X 2Your Zeta Joint Card offers you both full access to your money both online or in person. Both you and #{user.partner.first_name} get your own cards, with notifications about all your transactions.➜ A NO-FEE JOINT ACCOUNTYour joint account helps you and #{user.partner.first_name} stay in sync about your money. Automatically fund your account, reserve money for your bills or access cash for free via your local AllPoint ATM.➜ YOUR ZETA JOINT CARD APPThe Zeta Card App helps you manage your money anywhere, anytime. Whether you need to freeze your card, find an ATM, or message your partner about a transaction, our app takes care of that.➜ YOUR VERY OWN CONCIERGEWe obsess over our members (ie. you!). If you need help, have a question or just want to talk about the weather, you have a dedicated Zeta Concierge who’s got your back.
        Ready to take the plunge together? Start by funding your Zeta Joint Card.
        The Zeta Joint Card and Joint Account is offered by Piermont Bank, Member FDIC. Zeta Help Inc. is a service provider of the issuing bank. All deposit accounts of the same ownership and/or vesting held at the issuing bank are combined and insured under an FDIC Certificate, up to $500,000. The Zeta Joint Debit Card, provided by Mastercard, may be used everywhere where Mastercard Debit Cards are accepted.
      BODY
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
          "PS. Don't forget to set up your direct deposit to claim your $17 bonus from #{referrer.first_name}!"
        )
      end
    end
  end
end
