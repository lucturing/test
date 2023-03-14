require 'rails_helper'

RSpec.describe PersonalAccountMailer, type: :mailer do
  describe '#rejected' do
    let(:user) { create :user }
    let(:mail) { described_class.rejected(user: user) }

    it 'renders the headers' do
      expect(mail.subject).to eq('Your Personal Zeta Account Application')
      expect(mail.to).to eq([user.delivery_email])
      expect(mail.from).to eq(['hello@askzeta.com'])
    end

    it 'renders the copy' do
      body = Nokogiri.HTML(mail.body.encoded)
      paragraphs = body.search('p').to_a.join("\n")

      expect(paragraphs).to eq <<~BODY.chomp
        Hi #{user.first_name},
        Thanks a ton for your interest in Zeta!
        Unfortunately, we could not open your Zeta Personal Account.
        If you think we might have made a mistake, feel free to send us an email. Otherwise, we hope our paths cross again in the future.
        With regrets,
        Team Zeta
        PLEASE DO NOT REPLY TO THIS EMAIL WITH YOUR PRIVATE INFORMATION.
      BODY
    end
  end

  describe '#allow_list_enabled' do
    let(:user) { create :user }
    let(:mail) { described_class.allow_list_enabled(user: user) }

    it 'renders the headers' do
      expect(mail.subject).to eq('Your Personal Account is ready!')
      expect(mail.to).to eq([user.delivery_email])
      expect(mail.from).to eq(['support@askzeta.com'])
    end

    it 'renders the copy' do
      body = Nokogiri.HTML(mail.body.encoded)
      paragraphs = body.search('p').to_a.join("\n")

      expect(paragraphs).to eq <<~BODY.chomp
        We have great news, your personal account is waiting for you with open arms. To claim it, just follow these easy steps:
        Log into the app.
        Tap your team name on the top left of your Overview.
        Tap "claim" next to your personal account.
        Voila! You've claimed your personal account and joined the elite group of beta testers. As a member, you get to try out our personal bank accounts before everyone else. But, that's not all! We want to hear about your experience, so don't be shy and let us know in the app or send an email to Alexis our new Personal Account Product Manager at alexis@askzeta.com.
        Here are just a few of the amazing features you can look forward to:
        All your accounts in one place for easier management, no more flipping through tabs.
        Instantly transfer money between your joint and personal accounts, just like that!
        Manage your personal bills more seamlessly, no more fuss.
        Easily distinguish between your joint and personal cards, you'll never mix them up again.
        Cheers,
        Team Zeta
      BODY
    end
  end

  describe '#allow_list_reminder' do
    let(:user) { create :user }
    let(:mail) { described_class.allow_list_reminder(user: user) }

    it 'renders the headers' do
      expect(mail.subject).to eq(
        "Don't forget about your Zeta Personal Account"
      )
      expect(mail.to).to eq([user.delivery_email])
      expect(mail.from).to eq(['support@askzeta.com'])
    end

    it 'renders the copy' do
      body = Nokogiri.HTML(mail.body.encoded)
      paragraphs = body.search('p').to_a.join("\n")

      expect(paragraphs).to eq <<~BODY.chomp
        You were recently selected to be part of the Zeta Personal Account, and all you need is to claim your new account! To claim it, just follow these easy steps:
        Log into the app.
        Tap your team name on the top left of your Overview.
        Tap "claim" next to your personal account.
        Voila! You've claimed your personal account and joined the elite group of beta testers. As a member, you get to try out our personal bank accounts before everyone else.
        Here are just a few of the amazing features you can look forward to:
        All your accounts in one place for easier management, no more flipping through tabs.
        Instantly transfer money between your joint and personal accounts, just like that!
        Manage your personal bills more seamlessly, no more fuss.
        Easily distinguish between your joint and personal cards, you'll never mix them up again.
        Cheers,
        Team Zeta
      BODY
    end
  end
end
