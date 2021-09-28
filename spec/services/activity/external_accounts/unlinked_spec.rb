require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::ExternalAccounts::Unlinked do
  let!(:account) { create(:account, team: create(:team)) }
  let!(:user) { account.users.first }

  let(:external_account) do
    create :external_account,
           name: 'Awesome',
           creator_id: user.id,
           account: account
  end

  let(:event) do
    ActivityEvent.new(
      user: user,
      event: described_class::EVENT,
      meta: {
        id: external_account.id
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe 'constants' do
    it 'has the correct value for EVENT' do
      expect(described_class::EVENT).to eq 'external_account_unlinked'
    end
  end

  describe '#process' do
    it_behaves_like 'an activity that creates an alert' do
      let(:title) { '⚠️ Alert: Your credit card is unlinked.' }
      let(:body) do
        'We lost connection to your Awesome bill. Relink it to keep updating your bill reserve.'
      end
      let(:meta) { event.meta.merge(grouping: 'bills') }
    end

    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { '⚠️ Alert: Your credit card is unlinked.' }
      let(:body) { 'Tap for more details' }
      let(:meta) do
        event.meta.merge(
          alert_id: alert.id,
          grouping: 'bills',
          team_id: account.team.id
        )
      end
      let(:priority) { 'high' }
      let(:no_rollup) { true }
    end

    it 'returns false if the external_account cant be located or doesnt belong to the user' do
      external_account.update!(creator: create(:user))
      expect(PushNotifications::Creator).to_not receive(:new)
      expect(subject.process).to eq false
    end

    it 'returns false if the external_account is linked' do
      external_account.update(linked: true)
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
