require 'rails_helper'

RSpec.describe Activity::Cards::RemindToActivate do
  let(:account) { create(:account, team: create(:team)) }
  let!(:user) { account.users.first }
  let(:card) { create(:card, account: account) }
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'card_awaiting_activation',
      meta: {
        id: card.id
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe 'contants' do
    it 'has the correct value for EVENT' do
      expect(
        Activity::Cards::RemindToActivate::EVENT
      ).to eq 'card_awaiting_activation'
    end
  end

  describe '#process' do
    it 'creates a push notification to the user' do
      creator =
        PushNotifications::Creator.new(
          user: user,
          title: '',
          body: '',
          event: ''
        )
      expect(creator).to receive(:create)
      expect(PushNotifications::Creator).to receive(:new).with(
        user: user,
        title: 'Activate your Zeta Card',
        body: "We're here to make your life easier",
        event: Activity::Cards::RemindToActivate::EVENT,
        no_rollup: true,
        meta: {
          'id' => card.id,
          :grouping => 'overview',
          :team_id => account.team.id
        }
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
