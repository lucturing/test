require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Counterparties::Unlinked do
  let!(:user) { create(:user) }
  let(:account) { create(:account, team: create(:team)) }
  let(:counterparty) do
    create(
      :counterparty,
      creator: user,
      name: 'Awesome',
      linked: false,
      account: account
    )
  end
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: described_class::EVENT,
      meta: {
        id: counterparty.id
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe 'constants' do
    it 'has the correct value for EVENT' do
      expect(described_class::EVENT).to eq 'counterparty_unlinked'
    end
  end

  describe '#process' do
    it_behaves_like 'an activity that creates an alert' do
      let(:title) { '⚠️ Alert: Your Awesome account is unlinked.' }
      let(:body) do
        'We lost connection to your Awesome account. Relink to update.'
      end
      let(:meta) { event.meta.merge(grouping: 'counterparties') }
    end

    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { '⚠️ Alert: Your Awesome account is unlinked.' }
      let(:body) { 'Tap for more details' }
      let(:meta) do
        event.meta.merge(
          alert_id: alert.id,
          grouping: 'counterparties',
          team_id: account.team.id
        )
      end
      let(:priority) { 'high' }
      let(:no_rollup) { true }
    end

    it 'returns false if the counterparty cant be located or doesnt belong to the user' do
      subject
      AccessibleCounterparty.delete_all
      expect(PushNotifications::Creator).to_not receive(:new)
      expect(subject.process).to eq false
    end

    it 'returns false if the counterparty is linked' do
      counterparty.update(linked: true)
      expect(PushNotifications::Creator).to_not receive(:new)
      expect(subject.process).to eq false
    end

    it_behaves_like 'it creates a todo alert' do
      let(:cta) { 'Relink' }
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
