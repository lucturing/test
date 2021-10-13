require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Transfers::DepositPosted do
  let(:account) { create(:account, team: create(:team)) }
  let!(:user) { account.users.first }
  let!(:transfer) do
    create :transfer,
           creator: user,
           to: account,
           from: create(:counterparty, creator: user),
           amount_in_cents: 1000
  end

  before { transfer.update!(completion_estimate: Date.parse('2021-05-09')) }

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

  describe 'constants' do
    it 'has the correct value for EVENT' do
      expect(described_class::EVENT).to eq 'deposit_posted'
    end
  end

  describe '#process' do
    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { 'Deposit to Available to Spend' }
      let(:body) { "+$10.00 \nFunds will be available on May 9th" }
      let(:meta) do
        event.meta.merge(grouping: 'transfers', team_id: account.team.id)
      end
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
