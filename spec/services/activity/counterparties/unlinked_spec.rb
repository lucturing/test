require 'rails_helper'

RSpec.describe Activity::Counterparties::Unlinked do
  let!(:user) { create(:user) }
  let(:counterparty) do
    create(:counterparty, creator: user, name: 'Awesome', linked: false)
  end
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: Activity::Counterparties::Unlinked::EVENT,
      meta: { id: counterparty.id }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  before do
    AccessibleCounterparty.create(
      counterparty: counterparty, user: user, added_by_id: user.id
    )
  end

  describe 'contants' do
    it 'has the correct value for EVENT' do
      expect(
        Activity::Counterparties::Unlinked::EVENT
      ).to eq 'counterparty_unlinked'
    end
  end

  describe '#process' do
    it 'creates a push notification to the user' do
      creator =
        PushNotifications::Creator.new(
          user: user, title: '', body: '', event: ''
        )
      expect(creator).to receive(:create)
      expect(PushNotifications::Creator).to receive(:new).with(
        user: user,
        title: 'Your Awesome account is unlinked',
        body: 'Tap to relink',
        event: Activity::Counterparties::Unlinked::EVENT,
        meta: { 'id' => counterparty.id, grouping: 'counterparties' }
      ).and_return creator
      subject.process
    end

    it 'returns false if the counterparty cant be located or doesnt belong to the user' do
      AccessibleCounterparty.delete_all
      expect(PushNotifications::Creator).to_not receive(:new)
      expect(subject.process).to eq false
    end

    it 'returns false if the counterparty is linked' do
      counterparty.update(linked: true)
      expect(PushNotifications::Creator).to_not receive(:new)
      expect(subject.process).to eq false
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
