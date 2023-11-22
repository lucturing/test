# NO PAYCHECK because we didn’t detect a paycheck. We’ll try again on {mmm, dd}.
# PAYCHECK < EXPECTED because your paycheck was less than expected. Click below to update your automation.
# OVER ACH LIMIT You are over your ACH transfer limit. Message your Concierge for more info.
# ELSE  because there was an error, log in to the app and message your concierge for more info.

require 'rails_helper'

RSpec.describe AutomationPlusMailer, type: :mailer do
  let(:body) { Nokogiri.HTML(subject.body.encoded) }
  let(:paragraphs) do
    body.search('#body-content p').to_a.map(&:text).map(&:strip).join("\n")
  end
  let(:account) { create :account }
  let(:user) { account.primary_user }
  let(:date) { Date.parse('2021-05-24') }
  let(:automation) do
    create(
      :automation,
      account: account,
      name: 'Margie Moo',
      recurring_item_stream:
        create(:recurring_item_stream, merchant_name: 'Gusto')
    )
  end
  let(:automation_instance) do
    create(
      :automation_instance,
      automation_rule: create(:automation_rule, automation: automation),
      automation: automation,
      process_on: date
    ).tap do |pi|
      target = create(:account)
      pi.automation_disbursements.create(
        target: target,
        amount_in_cents: 1250_00
      )
    end
  end

  describe '#automation_instance_failed' do
    subject do
      described_class.automation_instance_failed(
        user: user,
        automation_instance: automation_instance
      )
    end

    it 'renders the headers' do
      expect(subject.subject).to eq(
        'Action required: Your Margie Moo automation expired'
      )
      expect(subject.to).to eq([user.email])
      expect(subject.from).to eq(['concierge@askzeta.com'])
    end

    it 'renders the title' do
      expect(body.search('#body-content h1').text).to eq(
        'Your Margie Moo automation expired'
      )
    end

    it 'renders the copy' do
      expected = <<~BODY.chomp
      Your Margie Moo automation expired because we didn't detect a Gusto deposit for at least $1,250.00 between May 19th and May 29th. You can process it manually by clicking the link below.
      Did something change with your paycheck info? No worries, tap below to update your paycheck Automation, so we can smoothly process the automation on your next payday.
      Need a hand setting up your Automation? Message your Zeta Concierge in app.
      Cheers,
      Zeta Concierge
      BODY

      expect(paragraphs).to eq expected
    end

    context 'when there are transactions that match the paycheck, but not enough to run the automation' do
      let!(:tran) do
        create(
          :tran,
          amount_in_cents: 200_00,
          occurred_at: date - 1.day,
          recurring_item_stream: automation.recurring_item_stream
        )
      end

      before do
        automation_instance.update(matched_nsf_tran_ids: [tran.id.to_s])
      end

      it 'renders the copy' do
        expected = <<~BODY.chomp
          Your Margie Moo automation expired because your Gusto deposit was not enough to process your automation. You can process it manually by clicking the link below.
          Did something change with your paycheck info? No worries, tap below to update your paycheck Automation, so we can smoothly process the automation on your next payday.
          Need a hand setting up your Automation? Message your Zeta Concierge in app.
          Cheers,
          Zeta Concierge
        BODY

        expect(paragraphs).to eq expected
      end
    end

    it 'renders the cta' do
      expect(body).to contain_link(
        path: "payday?id=#{automation_instance.id}",
        title: 'View Automation'
      )
    end
  end

  describe '#automation_instance_delayed' do
    subject do
      described_class.automation_instance_delayed(
        user: user,
        automation_instance: automation_instance
      )
    end

    it 'renders the headers' do
      expect(subject.subject).to eq('Update about your Margie Moo automation')
      expect(subject.to).to eq([user.email])
      expect(subject.from).to eq(['concierge@askzeta.com'])
    end

    it 'renders the header text' do
      expect(body.search('h1').text).to eq(
        "Your Margie Moo automation for May 24th didn't process"
      )
    end

    it 'renders the copy' do
      expected = <<~BODY.chomp
      #{user.first_name},
      Your Margie Moo automation for May 24th didn't process because we didn't detect a Gusto transaction. We'll keep trying to process your automation for five more days.
      Your paycheck may be delayed because
      Your original payday fell on a federal holiday.
      Your original payday fell on a weekend.
      There was an issue processing your payroll through your payroll provider.
      If you have any questions, feel free to message your Concierge in-app.
      Cheers,Your Zeta Concierge
      BODY

      expect(paragraphs).to eq expected
    end

    it 'renders the cta' do
      expect(body).to contain_link(
        {
          path: "payday?id=#{automation_instance.id}",
          title: 'View Automation'
        }
      )
    end
  end

  describe '#automation_instance_succeeded' do
    let!(:tran) do
      create(
        :tran,
        amount_in_cents: 899_99,
        occurred_at: date - 1.day,
        recurring_item_stream: automation.recurring_item_stream
      ).tap { |tran| automation_instance.update(tran: tran) }
    end
    subject do
      described_class.automation_instance_succeeded(
        user: user,
        automation_instance: automation_instance,
        disbursements: [
          OpenStruct.new(
            expected_or_processed_amount_in_cents: 10_00,
            to: Account.last,
            to_type: 'Account',
            transfer: OpenStruct.new(id: 'transfer_id', status: 'pending'),
            name: 'Another Account',
            icon_url: 'abc.png'
          )
        ]
      )
    end

    it 'renders the headers' do
      expect(subject.subject).to eq('Your Margie Moo automation is on its way')
      expect(subject.to).to eq([user.email])
      expect(subject.from).to eq(['concierge@askzeta.com'])
    end

    it 'renders the header text' do
      expect(body.search('h1').text).to eq(
        "We're processing your Margie Moo automation"
      )
    end

    it 'renders the copy' do
      expected = <<~BODY.chomp
      #{user.first_name},
      We detected your paycheck and are processing your Margie Moo automation. Here are the details below:
      Paycheck
      Margie Moo
      +$899.99
      Bills
      No bills selected
      Goals
      No goals selected
      Linked Accounts
      Another Account
      $10.00
      Cheers,Your Zeta Concierge
      BODY

      expect(paragraphs).to eq expected
    end

    it 'renders the cta' do
      expect(
        body.search('a').find { |a| a.inner_text.strip == 'View Automation' }[
          'href'
        ]
      ).to end_with("payday?id=#{automation_instance.id}")
    end
  end

  describe '#enabled' do
    let(:feature) do
      create(:team_feature, name: TeamFeature::PAYCHECK_AUTOMATION)
    end
    let(:activated_at) { Date.parse('2023-05-15') }
    let!(:feature_access) do
      create(
        :feature_access,
        feature: feature,
        owner: team,
        activated_at: activated_at
      )
    end
    let(:team) { create(:team, name: 'Noodlesnoots') }
    let!(:waitlist_signup) do
      create(
        :waitlist_signup,
        waitlist: create(:waitlist, :automation_plus),
        creator: user,
        member: team,
        metadata: metadata
      )
    end
    let(:metadata) do
      { 'groupType': 'individual', 'plan': 'monthly', 'pricing': 299 }
    end
    subject do
      described_class.enabled(
        user: user,
        feature_access: feature_access,
        group_type: metadata[:groupType],
        plan: metadata[:plan],
        pricing: metadata[:pricing]
      )
    end

    it 'renders the headers' do
      expect(subject.subject).to eq('Your Automation+ Free Trial Starts Now!')
      expect(subject.to).to eq([user.email])
      expect(subject.from).to eq(['concierge@askzeta.com'])
    end

    context 'for a monthly subscription' do
      let(:metadata) do
        { 'groupType': 'individual', 'plan': 'monthly', 'pricing': 299 }
      end

      it 'renders the copy' do
        expected = <<~BODY.chomp
        Hey #{user.first_name},
        Welcome to Automation+! Our mission is to help you put your finances on autopilot so you can focus on what matters most.
        Your free trial starts today, and you have 30 days to explore all the features and benefits of Automation+ at no cost. At the end of your trial period on Jun 14, 2023, your personal account will be automatically charged $2.99 for the monthly subscription.
        If you have any questions or concerns or need assistance, feel free to message us in the app.
        Cheers,
        Zeta Concierge
      BODY

        expect(paragraphs).to eq expected
      end
    end

    context 'for a yearly subscription' do
      let(:metadata) do
        { 'groupType': 'joint', 'plan': 'yearly', 'pricing': 9999 }
      end

      it 'renders the copy' do
        expected = <<~BODY.chomp
        Hey #{user.first_name},
        Welcome to Automation+! Our mission is to help you put your finances on autopilot so you can focus on what matters most.
        Your free trial starts today, and you have 30 days to explore all the features and benefits of Automation+ at no cost. At the end of your trial period on Jun 14, 2023, Team Noodlesnoots' account will be automatically charged $99.99 for the yearly subscription.
        If you have any questions or concerns or need assistance, feel free to message us in the app.
        Cheers,
        Zeta Concierge
      BODY

        expect(paragraphs).to eq expected
      end
    end
  end
end
