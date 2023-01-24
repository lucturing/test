require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Accounts::BillReserveChanged do
  let!(:user_team) do
    account.team.tap do |t|
      t.team_memberships.update_all(push_balance_updates: true)
    end
  end
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let!(:partner) { account.users.last }
  let!(:rel) { Relationship.create_couple(user: user, partner: partner) }
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'bill_reserve_changed',
      meta: {
        id: account.id,
        responsible_id: partner.id
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe 'constants' do
    it 'has the correct value for EVENT' do
      expect(
        Activity::Accounts::BillReserveChanged::EVENT
      ).to eq 'bill_reserve_changed'
    end
  end

  describe '#process' do
    it 'will only alert the user once' do
      expect(Alert).to receive(:create).exactly(1).times.and_call_original
      subject.process
      subject.process
      subject.process
    end

    it_behaves_like 'an activity that creates an alert' do
      let(:title) { 'Your money just got smarter 💡' }
      let(:body) { "#{partner.first_name} turned on bill reserve." }
      let(:expires_at) { 5.days.from_now }
      let(:team) { user_team }
    end

    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { 'Your money just got smarter 💡' }
      let(:body) { "#{partner.first_name} turned on bill reserve." }
      let(:meta) do
        event.meta.merge(
          alert_id: alert.id,
          grouping: 'bill_reserve',
          team_id: user_team.id
        )
      end
    end
  end

  describe '#process_async' do
    it 'calls enqueue the job' do
      expect(event).to receive(:id).and_return 123
      expect(Activity::AsyncProcessJob).to receive(:perform_later).with(
        activity_event_id: 123
      )
      subject.process_async
    end
  end
end
