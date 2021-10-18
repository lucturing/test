require 'rails_helper'

RSpec.describe Activity::Goals::RecurringTransferCreated do
  let(:account) { create(:account, team: create(:team)) }
  let(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end

  let(:cp) { create(:counterparty, creator: user) }

  let(:goal) do
    create(
      :goal,
      creator: user,
      user_ids: account.user_ids,
      nickname: 'My Goal'
    )
  end

  let!(:rt) { create(:recurring_transfer, creator: user, from: cp, to: goal) }

  let(:event) do
    ActivityEvent.new(
      user: partner,
      event: 'goal_recurring_transfer_created',
      meta: {
        id: goal.id,
        recurring_transfer_id: rt.id
      }
    )
  end

  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    before { partner.update(push_partner_alerts: true) }

    it 'doesnt notify if the user doesnt receive partner alerts' do
      partner.update(push_partner_alerts: false)
      expect(PushNotifications::Creator).to_not receive(:new)
      subject.process
    end

    it 'doesnt notify if the user is also the creator' do
      event.user = user
      expect(PushNotifications::Creator).to_not receive(:new)
      subject.process
    end

    it 'doesnt notify if the transfer doesnt involve a goal' do
      rt.update(from: account, to: cp)
      expect(PushNotifications::Creator).to_not receive(:new)
      subject.process
    end

    it 'sends a push notification with expected args' do
      pn =
        PushNotifications::Creator.new(
          user: user,
          title: '',
          body: '',
          event: '',
          meta: {}
        )
      expect(pn).to receive(:create)
      expect(PushNotifications::Creator).to receive(:new).with(
        user: partner,
        title: "#{user.first_name} set up an auto-save 🏦",
        body:
          "#{user.first_name} set up an auto-save for #{goal.nickname} goal.",
        event: 'goal_recurring_transfer_created',
        meta: {
          :alert_id => a_kind_of(Integer),
          :team_id => account.team.id,
          'id' => goal.id,
          :grouping => 'goals',
          'recurring_transfer_id' => rt.id
        }
      ).and_return pn
      subject.process
    end
  end
end
