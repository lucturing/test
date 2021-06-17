require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Accounts::FboReminder do
  let!(:account) { create :account }
  let(:user) { account.users.first }
  let!(:partner) { account.users.last }
  let(:event) { ActivityEvent.new(user: user, event: described_class::EVENT) }
  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    before { [partner, user].each { |u| u.update(features: %w[fbo_opt_in]) } }

    context 'user does not need to opt-in' do
      let!(:pending_fbo_migration) do
        partner.create_fbo_pending_migration!(
          account: partner.main_account,
          date_of_birth: 'Bloop',
          ssn_token: 'Bloop',
          ssn_last_4: 'Bloop',
          city: 'Bloop',
          state: 'Bloop',
          street_address_1: 'Bloop',
          zipcode: 'Bloop'
        )
      end
      # @annarankin - this doesnt pass - the user has the fbo_opt_in feature and a miser account
      it 'does not send an alert or push notification' do
        expect { subject.process }.to_not(
          change { [Alert.count, PushEvent.count] }
        )
      end
    end

    context 'user still needs to opt in' do
      it_behaves_like 'an activity that creates an alert' do
        let(:title) do
          '⚠️ Alert: Opt-in today to get access to our most requested features!'
        end
        let(:body) do
          'Take two minutes to confirm your info and upgrade your account.'
        end
        let(:meta) { { grouping: 'fbo_migration' } }
      end

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) do
          '⚠️ Alert: Opt-in today to get access to our most requested features!'
        end
        let(:body) do
          'Take two minutes to confirm your info and upgrade your account.'
        end
        let(:meta) { { alert_id: alert.id, grouping: 'fbo_migration' } }
      end

      it_behaves_like 'it creates a todo alert' do
        let(:cta) { 'Opt-in' }
      end
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
