require 'rails_helper'
require 'support/shared_examples/an_activity'
include ApplicationHelper

RSpec.describe Activity::Goals::GoalUpdated do
  let!(:user) { create(:user, :with_account, :with_partner) }
  let!(:user_team) { create(:team) }
  let!(:team_account) do
    create(:account_team, account: user.main_account, team: user_team)
  end
  let!(:partner) { user.partner }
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
  let(:meta) { { grouping: 'goals', team_id: user_team.id } }
  let(:event_name) { Activity::Goals::GoalUpdated::EVENT }
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: event_name,
      meta: {
        grouping: 'goals'
      }
    )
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

  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    before { partner.update(push_partner_alerts: true) }

    it 'doesnt notify if the user doesnt receive partner alerts' do
      partner.update(push_partner_alerts: false)
      expect(PushNotifications::Creator).to_not receive(:new)
      subject.process
    end

    context 'updating both target_amount_in_cents and target_date' do
      before do
        goal.update(target_amount_in_cents: 5_00, target_date: 2.days.from_now)
      end

      let(:body) do
        "#{user.first_name} updated your #{goal.nickname} goal. Your target amount is now $#{cents_to_dollars(goal.target_amount_in_cents)} by #{goal.target_date.strftime('%b %d, %Y')}"
      end

      # it_behaves_like 'an activity that creates an alert' do
      #   let(:title) { 'Give your Zeta card some love 💚' }
      #   let(:body) do
      #     'Using your Zeta 💳 is an easy way to simplify your shared expenses.'
      #   end
      #   let(:meta) { event.meta.merge(grouping: 'overview') }
      #   let(:team) { user_team }
      # end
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
