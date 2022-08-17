require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Accounts::SetBillReserveReminder do
  let(:user_team) { create(:team) }
  let(:account) { create(:account, :miser) }
  let!(:team_account) do
    create(:account_team, account: account, team: user_team)
  end
  let!(:user) { account.users.first }

  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'set_bill_reserve_reminder',
      meta: {
        id: account.id
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe 'constants' do
    it 'has the correct value for EVENT' do
      expect(described_class::EVENT).to eq 'set_bill_reserve_reminder'
    end
  end

  describe '#process' do
    let(:joint_account_push_body) do
      "Get ahead of the game and set up Team #{user_team.name.possessive} Bill Reserve"
    end

    it_behaves_like 'an activity that creates an alert' do
      let(:title) { '💡 Zeta Insider Tip: Let’s Prep' }
      let(:body) { joint_account_push_body }
      let(:meta) { { :grouping => 'bill_reserve', 'id' => account.id } }
      let(:team) { user_team }
    end

    context 'presents a different greeting depending on the day' do
      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { '💡 Zeta Insider Tip: Let’s Prep' }
        let(:body) { joint_account_push_body }
        let(:meta) do
          {
            :grouping => 'bill_reserve',
            :alert_id => alert.id,
            'id' => account.id,
            :team_id => user_team.id
          }
        end
      end
    end

    it 'returns the correct push notification body for individual accounts' do
      account.update(account_type: 'individual')
      expect(subject.body).to eq(
        'Get ahead of the game and set up your personal Bill Reserve.'
      )
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
