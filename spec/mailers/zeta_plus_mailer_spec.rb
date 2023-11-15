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

  describe '#enabled' do
    let(:mail) do
      ZetaPlusMailer.enabled(user: user, subscription: subscription)
    end

    let(:team) { account.team.tap { |t| t.update(name: 'Noodlesnoots') } }
    let(:subscription) do
      create(
        :subscription,
        :active,
        free_trial_ends_on: Date.parse('2023-06-14'),
        amount_in_cents: 80_32,
        subscriber: team.household,
        billing_account: account,
        subscription_plan: create(:subscription_plan, frequency: :yearly)
      )
    end
    subject { described_class.enabled(user: user, subscription: subscription) }

    it 'renders the headers' do
      expect(subject.subject).to eq('Your Zeta+ Free Trial Starts Now!')
      expect(subject.to).to eq([user.email])
      expect(subject.from).to eq(['concierge@askzeta.com'])
    end

    it 'renders the title' do
      expect(body.search('#body-content h1').text).to eq('Welcome to Zeta+!')
    end

    context 'for a monthly subscription' do
      before { account.update(account_type: :individual) }
      let(:subscription) do
        create(
          :subscription,
          :active,
          free_trial_ends_on: Date.parse('2023-06-14'),
          amount_in_cents: 80_32,
          subscriber: team.household,
          billing_account: account,
          subscription_plan: create(:subscription_plan, frequency: 'monthly')
        )
      end

      it 'renders the copy' do
        expected = <<~BODY.chomp
        Our mission is to help you put your finances on autopilot so you can focus on what matters most.
        Your free trial starts today, and you have 30 days to explore all the features and benefits of Zeta+ at no cost. At the end of your trial period on Jun 14, 2023, your personal account will be automatically charged $80.32 for the monthly subscription.
        If you have any questions or concerns or need assistance, feel free to message us in the app.
        Cheers,
        Zeta Concierge
      BODY

        expect(paragraphs).to eq expected
      end
    end

    context 'for a yearly subscription' do
      let(:subscription) do
        create(
          :subscription,
          :active,
          free_trial_ends_on: Date.parse('2023-06-14'),
          amount_in_cents: 99_99,
          subscriber: team.household,
          billing_account: account,
          subscription_plan: create(:subscription_plan, frequency: 'yearly')
        )
      end

      it 'renders the copy' do
        expected = <<~BODY.chomp
        Our mission is to help you put your finances on autopilot so you can focus on what matters most.
        Your free trial starts today, and you have 30 days to explore all the features and benefits of Zeta+ at no cost. At the end of your trial period on Jun 14, 2023, Team Noodlesnoots' account will be automatically charged $99.99 for the yearly subscription.
        If you have any questions or concerns or need assistance, feel free to message us in the app.
        Cheers,
        Zeta Concierge
      BODY

        expect(paragraphs).to eq expected
      end
    end
  end
end
