require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::ExternalAccounts::NoData do
  let!(:account) { create(:account, team: create(:team)) }
  let!(:user) { account.users.first }

  let(:external_account) do
    create :external_account, name: 'Awesome', creator_id: user.id
  end
  let!(:bill) { create(:bill, source: external_account, creator: user) }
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
      expect(described_class::EVENT).to eq 'external_account_no_data'
    end
  end

  describe '#process' do
    it_behaves_like 'an activity that creates an alert' do
      let(:title) { '⚠️ Your Awesome card is unable to share data.' }
      let(:body) { 'Tap here to manage this bill manually.' }
      let(:meta) { event.meta.merge(grouping: 'bills') }
    end

    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { '⚠️ Your Awesome card is unable to share data.' }
      let(:body) { 'Tap here to manage this bill manually.' }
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

    it 'returns false if the external_account has no bills' do
      Bill.destroy_all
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
