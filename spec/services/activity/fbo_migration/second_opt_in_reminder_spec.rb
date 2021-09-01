require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::FboMigration::SecondOptInReminder do
  let!(:user) { create(:user) }
  let!(:account) { create :account, :miser, owners: [user] }
  let(:event) { ActivityEvent.new(user: user, event: described_class::EVENT) }
  let(:subject) { described_class.new(activity_event: event) }

  describe 'constants' do
    it 'has the correct value for EVENT' do
      expect(described_class::EVENT).to eq 'second_opt_in_reminder'
    end
  end

  before { user.update!(features: %w[fbo_opt_in]) }

  describe '#process' do
    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { "⚠️  Alert: We're upgrading!" }
      let(:body) do
        'To continue using Zeta, please opt into your new account by Sept 24. Tap here to get started.'
      end
      let(:meta) { event.meta.merge(grouping: 'overview') }
      let(:priority) { 'high' }
      let(:no_rollup) { true }
    end

    it 'returns false if user has no miser account' do
      account.account_ownerships.destroy_all

      expect(PushNotifications::Creator).to_not receive(:new)
      expect(subject.process).to eq false
    end

    it 'returns false if the user has already opted in' do
      user.create_fbo_pending_migration!(
        account: account,
        ssn_last_4: '1111',
        ssn_token: 'tkn_123451111'
      )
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
