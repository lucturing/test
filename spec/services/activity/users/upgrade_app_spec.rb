require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Users::UpgradeApp do
  let!(:user) { create(:user, :with_partner) }
  let(:event) { ActivityEvent.new(user: user, event: described_class::EVENT) }
  let(:subject) { described_class.new(activity_event: event) }

  describe 'constants' do
    it 'has the correct value for EVENT' do
      expect(described_class::EVENT).to eq 'upgrade_app'
    end
  end

  describe '#process' do
    let(:title) { "📣  See what's new." }
    let(:body) { 'Tap to update your app and get the latest features.' }

    it_behaves_like 'an activity that creates an alert'

    it_behaves_like 'an activity that creates a push notification' do
      let(:meta) do
        event.meta.merge(alert_id: alert.id, grouping: 'upgrade_app')
      end
      let(:priority) { 'high' }
      let(:no_rollup) { true }
    end

    it_behaves_like 'it creates a todo alert' do
      let(:cta) { 'Upgrade' }
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
