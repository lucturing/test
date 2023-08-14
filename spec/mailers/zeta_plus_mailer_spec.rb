require 'rails_helper'

RSpec.describe ZetaPlusMailer, type: :mailer do
  let(:user) { create(:user) }
  let(:account) { create(:account, owners: [user]) }
  let(:subscription) do
    create(
      :subscription,
      :active,
      subscriber: account.team.household,
      billing_account: account,
      first_billing_date: Date.parse('2023-06-26')
    )
  end
  let(:body) { Nokogiri.HTML(mail.body.encoded) }
  let(:paragraphs) do
    body.search('#body-content p').to_a.map(&:text).map(&:strip).join("\n")
  end

  describe 'trial_end_reminder' do
    let(:mail) do
      ZetaPlusMailer.trial_end_reminder(user: user, subscription: subscription)
    end

    it 'renders the headers' do
      expect(mail.subject).to eq('Your Zeta+ subscription starts on June 26')
      expect(mail.to).to eq([user.email])
      expect(mail.from).to eq(['concierge@askzeta.com'])
    end

    it 'renders the body' do
      expected = <<~BODY.chomp
        Hey #{user.first_name},
        Thanks for signing up for Automation+. This is a reminder that your Automation+ 30-day free trial is ending, and your monthly subscription will start on Jun 26, 2023 for $0.01.
        We want to hear from you, so if you have any questions or suggestions to improve your experience, please reply to this email and let us know. You can cancel or update your subscriptions anytime by messaging your Concierge.
        Cheers,
        Zeta Concierge
      BODY

      expect(paragraphs).to match(expected)
    end
  end

  describe '_TEMP_correction_mailer' do
    let(:mail) { ZetaPlusMailer._TEMP_correction_mailer(user: user) }

    it 'renders the headers' do
      expect(mail.subject).to eq('CORRECTION: Your Zeta+ subscription')
      expect(mail.to).to eq([user.email])
      expect(mail.from).to eq(['concierge@askzeta.com'])
    end

    it 'renders the body' do
      expected = <<~BODY.chomp
        Hey #{user.first_name},
        The previous email you received regarding the expiration of your free trial was sent in error. We apologize for the confusion — your subscription is currently active.
        Thank you,
        Zeta Concierge
      BODY

      expect(paragraphs).to match(expected)
    end
  end
end
