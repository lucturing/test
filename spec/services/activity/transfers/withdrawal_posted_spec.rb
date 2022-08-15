require 'rails_helper'
require 'support/shared_examples/an_activity'
include ApplicationHelper

RSpec.describe Activity::Transfers::WithdrawalPosted do
  let(:account) { create(:account, team: create(:team)) }
  let!(:user) { account.users.first }
  let!(:transfer) do
    create :transfer,
           creator: user,
           to: create(:counterparty, creator: user),
           from: from,
           amount_in_cents: 1000,
           cleared_at: 1.minutes.ago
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
    let(:the_title) { 'Withdrawal notification' }
    let(:joint_body) { <<~BODY }
      Team #{account.team.name}
      #{transfer.to.nickname}
      #{cents_to_dollars_string(transfer.amount_in_cents)}
      Funds will be available on #{transfer.cleared_at.strftime('%b %d')}
    BODY

    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { the_title }
      let(:body) { joint_body }
      let(:meta) do
        event.meta.merge(
          grouping: 'transfers',
          team_id: transfer.account.team.id
        )
      end
      let(:no_rollup) { true }
    end

    context 'with an individual account' do
      before { account.update(account_type: 'individual') }

      it 'returns the correct body' do
        expect(subject.body).to eq(<<~BODY)
          #{possessive(account.users.first.first_name)} personal account
          #{transfer.to.nickname}
          #{cents_to_dollars_string(transfer.amount_in_cents)}
          Funds will be available on #{transfer.cleared_at.strftime('%b %d')}
        BODY
      end
    end

    context 'when from a goal' do
      let(:from) do
        create :goal, creator: user, nickname: 'Vacation', account: account
      end
      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { the_title }
        let(:body) { joint_body }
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
