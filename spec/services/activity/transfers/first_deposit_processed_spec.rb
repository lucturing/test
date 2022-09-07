require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Transfers::FirstDepositProcessed do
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
        id: account.id,
        transfer_id: transfer.id
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe 'constants' do
    it 'has the correct value for EVENT' do
      expect(described_class::EVENT).to eq 'first_ach_deposit_processed'
    end
  end

  describe '#process' do
    it_behaves_like 'an activity that creates an alert' do
      let(:title) { "#{user.first_name} - You’re Making Money Moves" }
      let(:body) { 'Your first Zeta transfer is in progress 🙌' }
      let(:source) { transfer }
      let(:meta) { event.meta.merge(grouping: 'transfers') }
      let(:team) { user_team }
    end

    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { "#{user.first_name} - You’re Making Money Moves" }
      let(:body) { 'Your first Zeta transfer is in progress 🙌' }
      let(:meta) do
        event.meta.merge(
          alert_id: alert.id,
          grouping: 'transfers',
          team_id: user_team.id,
          transfer_id: transfer.id
        )
      end
      let(:priority) { 'high' }
      let(:no_rollup) { true }
    end

    context 'individual account' do
      before { account.update(account_type: 'individual') }
      it 'sends the correct notification title' do
        expect(subject.title).to eq "#{user.first_name} - It's happening 👀"
      end
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
