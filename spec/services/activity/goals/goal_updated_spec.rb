require 'rails_helper'
require 'support/shared_examples/an_activity'
include ApplicationHelper

RSpec.describe Activity::Goals::GoalUpdated do
  let!(:user) { create(:user, :with_account, :with_partner) }
  let!(:partner) { user.partner }
  let!(:goal) do
    create(
      :goal,
      account: user.main_account,
      creator: user,
      nickname: 'dave and busters fund'
    )
  end

  let(:event_name) { Activity::Goals::GoalUpdated::EVENT }

  let(:event) do
    ActivityEvent.new(user: user, event: event_name, meta: { id: goal.id })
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

  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    before { partner.update(push_partner_alerts: true) }

    it 'doesnt notify if the user doesnt receieve partner alerts' do
      partner.update(push_partner_alerts: false)
      expect(PushNotifications::Creator).to_not receive(:new)
      subject.process
    end

    it 'sends a push notification' do
      expect(PushNotifications::Creator).to receive(:new).with(
        user: partner,
        title: "Your #{goal.nickname} goal updated 🏆.",
        body:
          "#{user.first_name} updated your goal, amount to $#{cents_to_dollars(goal.target_amount_in_cents)} by #{goal.target_date.strftime('%m/%d/%Y')}",
        event: event_name,
        meta: {
          'id' => goal.id,
          :grouping => 'goals'
        },
        no_rollup: true,
        priority: 'high'
      ).and_return push_notif_creator
      subject.process
    end
  end
end
