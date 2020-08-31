require 'rails_helper'

RSpec.describe Activity::Goals::TargetReached do
  let(:user) { create(:user) }
  let!(:goal) do
    create(:goal, user_ids: [user.id], creator: user, nickname: 'Save Cash')
  end
  let(:event) do
    ActivityEvent.new(
      user: user, event: 'goal_target_reached', meta: { id: goal.id }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    it 'creates an alert for the user if they dont have a matching one for that goal' do
      expect { subject.process }.to change(Alert, :count).by(1)
      alert = user.reload.alerts.last
      expect(alert.title).to eq 'You made it! Save Cash is at 0%.'
      expect(alert.subtitle).to eq 'Click to celebrate with your partner'
      expect(alert.event).to eq Activity::Goals::TargetReached::EVENT
      expect(alert.meta).to eq({ 'id' => goal.id })
      expect(alert.source).to eq goal
    end

    it 'properly uses the partner name if there is one' do
      partner = create(:user)
      Relationship.create_couple(user: user, partner: partner)
      subject.process
      alert = user.reload.alerts.last
      expect(alert.subtitle).to eq 'Click to celebrate with ' +
           partner.first_name
    end

    it 'generates a push notification' do
      creator =
        PushNotifications::Creator.new(
          user: user, title: '', body: '', event: '', meta: {}
        )
      expect(creator).to receive(:create)
      expect(PushNotifications::Creator).to receive(:new).with(
        user: user,
        title: 'Congratulations. You made it 🥳',
        body:
          "Save Cash goal is at #{
            goal.funded_perc
          }%. Tap to celebrate with your partner.",
        event: Activity::Goals::TargetReached::EVENT,
        meta: { 'id' => goal.id, 'grouping' => 'goal_complete' }
      ).and_return creator
      subject.process
    end

    it 'doesnt create a funding alert if the user already has been alerted' do
      expect { subject.process }.to change(Alert, :count).by(1)
      expect { subject.process }.to_not change(Alert, :count)
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
