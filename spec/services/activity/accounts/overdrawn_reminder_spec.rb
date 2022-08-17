require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Accounts::OverdrawnReminder do
  let(:account) { create(:account, team: create(:team)) }
  let(:user) { account.users.first }

  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'overdrawn_reminder',
      meta: {
        id: account.id,
        balance: -1200
      }
    )
  end

  let(:subject) { described_class.new(activity_event: event) }

  before { user.update(pfm_user: create(:pfm_user, first_name: 'Dave')) }

  describe 'contants' do
    it 'has the correct value for EVENT' do
      expect(
        Activity::Accounts::OverdrawnReminder::EVENT
      ).to eq 'overdrawn_reminder'
    end
  end

  describe '#process' do
    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { '⚠️Alert: Negative account balance.' }
      let(:body) do
        "Please transfer $12.00 into Team #{account.team.name.possessive} account to bring your account positive. If you need help, message your Concierge."
      end
      let(:meta) do
        {
          'id' => account.id,
          'balance' => -1200,
          :grouping => 'overview',
          :team_id => account.team.id
        }
      end
      let(:no_rollup) { true }
      let(:priority) { 'high' }
    end

    it 'returns the correct push notification body for individual accounts' do
      account.update(account_type: 'individual')
      expect(
        subject.body
      ).to eq 'Please transfer $12.00 into your account to bring your account positive. If you need help, message your Concierge.'
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
