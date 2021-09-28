require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Transfers::FirstDepositPosted do
  let(:user_team) { create(:team) }
  let(:account) { create(:account) }
  let!(:team_account) do
    create(:account_team, account: account, team: user_team)
  end
  let!(:user) { account.users.first }
  let!(:transfer) do
    create :transfer,
           creator: user,
           to: account,
           from: create(:counterparty, creator: user),
           amount_in_cents: 1000
  end

  let(:event) do
    ActivityEvent.new(
      user: user,
      event: described_class::EVENT,
      meta: {
        id: transfer.id
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }
  before { transfer.update!(completion_estimate: Date.parse('2021-12-01')) }

  describe 'constants' do
    it 'has the correct value for EVENT' do
      expect(described_class::EVENT).to eq 'first_ach_deposit_posted'
    end
  end

  describe '#process' do
    it_behaves_like 'an activity that creates an alert' do
      let(:title) { 'Woo hoo! Here we go 🚛 💰' }
      let(:body) do
        'Your first Zeta deposit has arrived. For your security, for your first 30 days, your transfers will be held for 5 business days. Your funds will be available Dec 1st.'
      end
      let(:source) { transfer }
      let(:meta) { event.meta }
      let(:team) { user_team }
    end

    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { 'Woo hoo! Here we go 🚛 💰' }
      let(:body) { 'Your first Zeta deposit has arrived.' }
      let(:meta) do
        { grouping: 'transaction', alert_id: alert.id, team_id: user_team.id }
      end
      let(:priority) { 'high' }
      let(:no_rollup) { true }
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
