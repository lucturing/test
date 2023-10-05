require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Accounts::Approved do
  let!(:user) { create(:user, first_name: 'Brian') }

  let!(:partner) { create(:user, first_name: 'Dave') }

  let!(:account) do
    create(
      :account,
      team: create(:team, name: 'borksters'),
      owners: [user, partner],
      account_type: 'joint'
    )
  end
  let!(:rel) { Relationship.create_couple(user: user, partner: partner) }

  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'account_approved',
      meta: {
        id: account.id
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    it 'creates an analytics event for the user' do
      subject.process
      expect(user.analytics_events.count).to eq 1
      evt = user.analytics_events.last
      expect(evt.name).to eq 'application-submitted'
      expect(evt.data).to eq({ 'response' => 'pass' })
      expect(evt.source).to eq 'ruby'
      expect(evt.target).to eq 'mixpanel'
    end

    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { 'Welcome to Team borksters 🎉' }
      let(:body) do
        "We can't wait to make your life a whole lot easier. We'll keep you updated with important notifications here."
      end
      let(:meta) do
        {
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

      expected_body = <<~BODY
        Hi there! I'm Sam, the Zeta Concierge assigned to help with anything that you may need. I wanted to reach out and introduce myself. If you have questions, need help with your account, or just want budgeting advice, I'm here for you!

        Some of our new users have questions about funding the account, getting their debit cards, setting up a direct deposit, or creating a budget. If any of that applies to you, I'm happy to help. I can even set aside time to work with you 1:1.

        Feel free to say hi back. 👋🏽
      BODY

      expect(convo.comments.first.body).to eq expected_body
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
