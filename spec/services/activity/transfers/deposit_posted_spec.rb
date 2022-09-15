require 'rails_helper'
require 'support/shared_examples/an_activity'
include ApplicationHelper

RSpec.describe Activity::Transfers::DepositPosted do
  let(:user_team) { create(:team) }
  let(:account) { create(:account) }
  let!(:team_account) do
    create(:account_team, account: account, team: user_team)
  end
  let!(:user) { account.users.first }

  let!(:counterparty) do
    create(:counterparty, creator: user, name: "O'briens pub")
  end
  let!(:transfer) do
    create :transfer,
           creator: user,
           to: account,
           from: counterparty,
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
    let(:joint_title) { "Deposit to #{transfer.to.nickname}" }

    let(:joint_body) { <<~BODY.chomp }
      Team #{user_team.name}
      #{transfer.to.nickname}
      #{cents_to_dollars_string(transfer.amount_in_cents, include_plus: true)}
      Funds will be available on #{transfer.completion_estimate.strftime('%b %d')}
    BODY

    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { joint_title }
      let(:body) { subject.body }
      let(:meta) do
        event.meta.merge(grouping: 'transfers', team_id: account.team.id)
      end
      let(:no_rollup) { true }
    end

    context 'with an individual account' do
      before { account.update(account_type: 'individual') }

      it 'has the correct title' do
        expect(subject.title).to eq(
          "#{user.first_name.possessive} personal account"
        )
      end

      it 'has the correct body' do
        expect(subject.body).to eq(<<~BODY.chomp)
          #{transfer.to.nickname}
          #{cents_to_dollars_string(transfer.amount_in_cents, include_plus: true)}
          Funds will be available on #{transfer.completion_estimate.strftime('%b %d')}
        BODY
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
