require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Accounts::Approved do
  let!(:user) do
    create(:user, pfm_user: create(:pfm_user, first_name: 'Brian'))
  end

  let!(:partner) do
    create(:user, pfm_user: create(:pfm_user, first_name: 'Dave'))
  end

  let!(:team) { create(:team) }
  let!(:account) { create(:account, team: team, owners: [user, partner]) }
  let!(:rel) { Relationship.create_couple(user: user, partner: partner) }

  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'account_created_as_partner',
      meta: {
        id: account.id
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    it 'sends the approved mailer' do
      mailer = AccountApplicationMailer.approved(user)
      expect(mailer).to receive(:deliver)
      expect(AccountApplicationMailer).to receive(:approved).with(
        user,
        account: account
      ).and_return mailer
      subject.process
    end

    it 'creates an analytics event for the user' do
      subject.process
      expect(user.analytics_events.count).to eq 1
      evt = user.analytics_events.last
      expect(evt.name).to eq 'application-submitted'
      expect(evt.data).to eq({ 'response' => 'pass' })
      expect(evt.source).to eq 'ruby'
      expect(evt.target).to eq 'mixpanel'
    end

    it_behaves_like 'an activity that creates an alert' do
      let(:title) { 'Welcome to Zeta Joint Cards 🎉' }
      let(:body) do
        "We can’t wait to make your life a whole lot easier. We'll keep you updated with important notifications here."
      end
    end

    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { 'Welcome to Zeta Joint Cards 🎉' }
      let(:body) { 'We can’t wait to make your life a whole lot easier.' }
      let(:meta) do
        {
          :alert_id => alert.id,
          :grouping => 'messages',
          :team_id => account.team.id,
          'id' => account.id
        }
      end
      let(:no_rollup) { true }
      let(:priority) { 'high' }
    end

    it 'creates a conversation with the user' do
      subject.process
      convo = user.conversations.last
      expect(convo).to have_attributes(
        subject: 'Welcome to Zeta! 👯‍♂️',
        helpdesk: true,
        chat_enabled: true,
        is_welcome: true,
        code: Conversation::PRODUCT_CODE
      )
      expect(
        convo.comments.first.body
      ).to eq "Hi Brian, so excited to be a part of your financial journey! I’m your dedicated Zeta Concierge and am here for any and all questions you may have.\n\nYou can message me if you get stuck or are curious about how something works. I’ll check in with you from time to time to see how things are going and can even do an onboarding session to help you and Dave get acquainted with Zeta.\n\nFeel free to say hi back. 👋🏾"
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
