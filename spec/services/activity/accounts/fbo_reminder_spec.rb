require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Accounts::FboReminder do
  let!(:account) { create :account, bank_client: 'miser', team: create(:team) }
  let(:user) { account.users.first }
  let!(:partner) { account.users.last }
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: described_class::EVENT,
      meta: {
        id: account.id
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    before { [partner, user].each { |u| u.update(features: %w[fbo_opt_in]) } }

    context 'user does not need to opt-in' do
      let!(:pending_fbo_migration) do
        user.create_fbo_pending_migration!(
          account: user.main_account,
          date_of_birth: 'Bloop',
          ssn_token: 'Bloop',
          ssn_last_4: 'Bloop',
          city: 'Bloop',
          state: 'Bloop',
          street_address_1: 'Bloop',
          zipcode: 'Bloop'
        )
      end

      it 'does not send an alert or push notification' do
        expect { subject.process }.to_not(
          change { [Alert.count, PushEvent.count] }
        )
      end
    end

    context 'user still needs to opt in' do
      it_behaves_like 'an activity that creates an alert' do
        let(:title) { '⚠️ Alert: Upgrade your account' }
        let(:body) do
          'Take two minutes to confirm your info and upgrade your account.'
        end
        let(:meta) { { :grouping => 'fbo_migration', 'id' => account.id } }
      end

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { '⚠️ Alert: Upgrade your account' }
        let(:body) do
          'Take two minutes to confirm your info and upgrade your account.'
        end
        let(:meta) do
          {
            :alert_id => alert.id,
            :grouping => 'fbo_migration',
            :team_id => account.team.id,
            'id' => account.id
          }
        end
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
