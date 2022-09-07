require 'rails_helper'
require 'support/shared_examples/an_activity'
include ApplicationHelper

RSpec.describe Activity::Goals::GoalUpdated do
  let!(:account) { create(:account, team: create(:team)) }
  let(:user) { account.users.first }
  let(:partner) { account.users.second }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end
  let!(:goal) do
    create(
      :goal,
      account: user.main_account,
      creator: user,
      nickname: 'dave and busters fund'
    )
  end

  let(:goal_name) { goal.nickname }
  let(:title) { "Your #{goal.nickname} goal updated 🏆." }
  let(:event_name) { Activity::Goals::GoalUpdated::EVENT }
  let(:event) do
    ActivityEvent.new(user: user, event: event_name, meta: { id: goal.id })
  end
  let(:meta) do
    {
      'id' => goal.id,
      :grouping => 'goals',
      :team_id => account.team.id,
      :goal_id => goal.id,
      :alert_id => a_kind_of(Integer)
    }
  end

  let(:push_notif_creator) do
    PushNotifications::Creator.new(
      user: partner,
      title: '',
      body: '',
      event: '',
      meta: {}
    )
  end

  let(:args) do
    {
      user: partner,
      title: title,
      body: body,
      event: event_name,
      meta: meta,
      no_rollup: true,
      priority: 'high'
    }
  end

  let(:body) do
    "#{user.first_name} updated your #{goal.nickname} goal. Your target amount is now $#{cents_to_dollars(goal.target_amount_in_cents)} by #{goal.target_date.strftime('%b %d, %Y')}"
  end

  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    before { partner.update(push_partner_alerts: true) }

    it 'doesnt notify if the user doesnt receive partner alerts' do
      partner.update(push_partner_alerts: false)
      expect(PushNotifications::Creator).to_not receive(:new)
      subject.process
    end

    it 'creates an alert' do
      user.alerts.destroy_all
      expect(user.alerts.count).to eq 0
      expect { subject.process }.to change(Alert, :count).by(1)
      alert = user.reload.alerts.last
      expect(alert.title).to eq title
      expect(alert.subtitle).to eq body
      expect(alert.expires_at).to_not eq nil
    end

    context 'updating both target_amount_in_cents and target_date' do
      it 'creates a push notification with the correct copy' do
        expect(PushNotifications::Creator).to receive(:new).with(
          args
        ).and_return push_notif_creator
        subject.process
      end
    end

    context 'no target date or target amount' do
      let(:body) { "#{user.first_name} updated your #{goal_name} goal." }

      it 'creates a push notification with the correct copy' do
        goal.update(target_date: nil, target_amount_in_cents: nil)
        expect(PushNotifications::Creator).to receive(:new).with(
          args
        ).and_return push_notif_creator
        subject.process
      end
    end

    context 'updating only the target_date' do
      let(:body) do
        "#{user.first_name} updated your #{goal_name} goal. Your target date is #{goal.target_date.strftime('%b %d, %Y')}"
      end
      it 'creates a push notification with the correct copy' do
        goal.update(target_amount_in_cents: nil)
        expect(PushNotifications::Creator).to receive(:new).with(
          args
        ).and_return push_notif_creator
        subject.process
      end
    end

    context 'updating only target_amount_in_cents' do
      let(:body) do
        "#{user.first_name} updated your #{goal_name} goal. Your target amount is now $#{cents_to_dollars(goal.target_amount_in_cents)}"
      end
      it 'sends a push notification with the correct body' do
        goal.update(target_date: nil, target_amount_in_cents: '30000')

        expect(PushNotifications::Creator).to receive(:new).with(
          args
        ).and_return push_notif_creator
        subject.process
      end
    end
  end
end
