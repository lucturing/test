require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Accounts::DirectDepositReminder do
  let(:user_team) { create(:team) }
  let(:account) { create(:account, :miser) }
  let!(:team_account) do
    create(:account_team, account: account, team: user_team)
  end
  let!(:user) { account.users.first }
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'direct_deposit_reminder',
      meta: {
        id: account.id
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    context 'direct deposit txs for users accounts exist already' do
      let!(:tx1) do
        create(
          :tran,
          account: user.accounts.first,
          direct_deposit: true,
          amount_in_cents: 75_000
        )
      end
      it 'does not send an alert or push notification' do
        expect { subject.process }.to_not(
          change { [Alert.count, PushEvent.count] }
        )
      end
    end

    context 'no direct deposit txs for users accounts' do
      it_behaves_like 'an activity that creates an alert' do
        let(:title) { '💡 Zeta Insider Tip:' }
        let(:body) do
          'Link direct deposit to Zeta so your card is always ready to go.'
        end
        let(:meta) { { :grouping => 'direct_deposit', 'id' => account.id } }
        let(:team) { user_team }
      end

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { '💡 Zeta Insider Tip:' }
        let(:body) do
          'Link direct deposit to Zeta so your card is always ready to go.'
        end
        let(:meta) do
          {
            :alert_id => alert.id,
            :grouping => 'alerts',
            'id' => account.id,
            :team_id => user_team.id
          }
        end
      end

      it_behaves_like 'it creates a todo alert' do
        let(:cta) { 'Set up direct deposit' }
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
