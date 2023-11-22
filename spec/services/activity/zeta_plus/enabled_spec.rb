require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::ZetaPlus::Enabled do
  let!(:account) { create(:account) }
  let(:team) { account.team }
  let(:user) { team.members.first }

  let(:event) do
    ActivityEvent.new(
      user: user,
      event: described_class::EVENT,
      meta: {
        team_id: team.id,
        subscription_id: subscription.id
      }
    )
  end
  let(:subscription) do
    create(:subscription, status: 'active', subscriber: team)
  end

  let(:subject) { described_class.new(activity_event: event) }

  describe 'constants' do
    it 'has the correct value for EVENT' do
      expect(described_class::EVENT).to eq 'zeta_plus_enabled'
    end
  end

  describe '#process' do
    before { team.update(name: 'Lunabear') }

    it_behaves_like 'an activity that creates an alert' do
      let(:title) { 'Welcome to Automation+ 🦾' }
      let(:body) do
        'Team Lunabear, your free trial starts today! Set up your automation and set your finances on autopilot.'
      end
      let(:meta) do
        {
          :grouping => 'zetaplus',
          'team_id' => team.id,
          'subscription_id' => subscription.id
        }
      end
      let(:expires_at) { 30.days.from_now }
      let(:team) { account.team }
    end

    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { 'Your free trial starts today. 🦾' }
      let(:body) { 'Automation+ is now enabled! Tap here to get started.' }
      let(:meta) do
        {
          :grouping => 'zetaplus',
          'team_id' => team.id,
          :alert_id => alert.id,
          'subscription_id' => subscription.id
        }
      end
      let(:no_rollup) { true }
      let(:priority) { 'high' }
    end

    it 'sends an email to the user' do
      expect(ZetaPlusMailer).to receive(:enabled).with(
        user: user,
        subscription: subscription
      ).and_return double(deliver_later: true)
      subject.process
    end
  end
end
