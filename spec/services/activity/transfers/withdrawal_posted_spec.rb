require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Transfers::WithdrawalPosted do
  let(:account) { create(:account, team: create(:team)) }
  let!(:user) { account.users.first }
  let!(:transfer) do
    create :transfer,
           creator: user,
           to: create(:counterparty, creator: user),
           from: from,
           amount_in_cents: 1000
  end
  let(:from) { account }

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

  before { Timecop.freeze Date.parse('2021-11-08') }
  after { Timecop.return }

  describe 'constants' do
    it 'has the correct value for EVENT' do
      expect(described_class::EVENT).to eq 'withdrawal_posted'
    end
  end

  describe '#process' do
    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { 'Withdrawal from Available to Spend' }
      let(:body) { "-$10.00 \nNov 8th" }
      let(:meta) do
        event.meta.merge(
          grouping: 'transfers',
          team_id: transfer.account.team.id
        )
      end
      let(:no_rollup) { true }
    end

    context 'when from a goal' do
      let(:from) do
        create :goal, creator: user, nickname: 'Vacation', account: account
      end
      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { 'Withdrawal from Vacation' }
        let(:body) { "-$10.00 \nNov 8th" }
        let(:meta) do
          event.meta.merge(grouping: 'transfers', team_id: account.team.id)
        end
        let(:no_rollup) { true }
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
