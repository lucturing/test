require 'rails_helper'
require 'support/shared_examples/an_activity'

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
    it_behaves_like 'an activity that creates an alert' do
      let(:title) { '⚠️ Alert: Your credit card is unlinked.' }
      let(:body) do
        'We lost connection to your Awesome bill. Relink it to keep updating your bill reserve.'
      end
      let(:meta) { event.meta.merge(grouping: 'counterparties') }
    end

    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { '⚠️ Alert: Your credit card is unlinked.' }
      let(:body) { 'Tap for more details' }
      let(:meta) do
        event.meta.merge(alert_id: alert.id, grouping: 'counterparties')
      end
      let(:priority) { 'high' }
      let(:no_rollup) { true }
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
