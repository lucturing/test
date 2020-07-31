require 'rails_helper'

RSpec.describe Activity::Goals::MilestoneReached do
  let(:user) { create(:user) }
  let!(:goal) do
    create(:goal, user_ids: [user.id], creator: user, nickname: 'Save Cash')
  end
  let(:event) do
    ActivityEvent.new(
      user: user, event: 'goal_milestone_reached', meta: { id: goal.id }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    it 'generates a push notification' do
      creator =
        PushNotifications::Creator.new(
          user: user, title: '', body: '', event: '', meta: {}
        )
      expect(creator).to receive(:create)
      expect(PushNotifications::Creator).to receive(:new).with(
        user: user,
        title: 'You and your partner are super savers!',
        body:
          "You saved 0% of your Save Cash goal 🎉.",
        event: Activity::Goals::MilestoneReached::EVENT,
        meta: { 'id' => goal.id, 'grouping' => 'goals' }
      ).and_return creator
      subject.process
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
