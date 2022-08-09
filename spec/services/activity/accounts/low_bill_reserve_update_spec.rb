require 'rails_helper'

RSpec.describe Activity::Accounts::LowBillReserveUpdate do
  let(:user_team) { create(:team) }
  let(:account) { create(:account, :miser) }
  let!(:team_account) do
    create(:account_team, account: account, team: user_team)
  end
  let!(:user) { account.users.first }
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'balance_update',
      meta: {
        id: account.id,
        balance: 120
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  before { user.update(pfm_user: create(:pfm_user, first_name: 'Dave')) }

  describe 'contants' do
    it 'has the correct value for EVENT' do
      expect(described_class::EVENT).to eq 'low_bill_reserve_update'
    end
  end

  describe '#process' do
    let(:alert) { create :alert }
    let(:creator) do
      PushNotifications::Creator.new(user: user, title: '', body: '', event: '')
    end

    let(:expected_title) { 'Action Recommended: Low bill reserve 🚨' }
    let(:expected_body) do
      "Is now a good time to add more funds to your Team #{user_team.name} account?"
    end

    before do
      allow(PushNotifications::Creator).to receive(:new).and_return creator
      allow(creator).to receive(:create) {
        create :push_event, push_rollup: create(:push_rollup)
      }
    end

    it 'creates a push notification to the user' do
      expect(Alert).to receive(:create).and_return alert

      expect(PushNotifications::Creator).to receive(:new).with(
        user: user,
        title: expected_title,
        body: expected_body,
        event: described_class::EVENT,
        meta: {
          'id' => account.id,
          'balance' => 120,
          :grouping => 'move_money',
          :alert_id => alert.id,
          :team_id => user_team.id
        },
        no_rollup: true,
        priority: 'high'
      ).and_return creator
      subject.process
    end

    it 'has the correct push notif body for an individual account' do
      account.update(account_type: 'individual')
      expect(subject.body).to eq(
        "Add more funds to your personal account's reserve."
      )
    end

    it 'creates an alert for the user' do
      expect(Alert).to receive(:create).with(
        user: user,
        title: expected_title,
        subtitle: expected_body,
        event: described_class::EVENT,
        team: user_team
      ).and_return alert
      expect(PushNotifications::Creator).to receive(:new).and_return creator
      subject.process
    end

    context 'user has already been alerted this week' do
      let!(:existing_alert) do
        create :alert, user: user, event: described_class::EVENT
      end

      it 'does not send an alert or push' do
        expect { subject.process }.to_not(
          change { [Alert.count, PushEvent.count] }
        )
      end
    end

    context 'user has an undismissed alert' do
      let!(:existing_alert) do
        create :alert,
               user: user,
               event: described_class::EVENT,
               created_at: 2.weeks.ago
      end

      it 'does not send an alert' do
        expect { subject.process }.to(change { PushEvent.count }.by(1))
        expect { subject.process }.to_not(change { Alert.count })
      end
    end

    context 'user has been alerted 3 times already' do
      let(:counter) do
        Caching::Counter.new(user, scope: described_class::EVENT)
      end
      before { counter.set(3) }

      it 'does not send an alert or push' do
        expect { subject.process }.to_not change {
                        [Alert.count, PushEvent.count]
                      }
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
