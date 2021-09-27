require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Counterparties::VerificationReminder do
  let!(:user) { create(:user) }
  let(:account) { create(:account, team: create(:team)) }
  let(:counterparty) do
    create(
      :counterparty,
      account: account,
      creator: user,
      name: 'Awesome',
      plaid_verification_status: Counterparty::MANUAL_VERIFICATION_KEY,
      plaid_institution_name: 'Chase'
    )
  end
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: Activity::Counterparties::VerificationReminder::EVENT,
      meta: {
        id: counterparty.id
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe 'contants' do
    it 'has the correct value for EVENT' do
      expect(
        Activity::Counterparties::VerificationReminder::EVENT
      ).to eq 'link_micro_deposits'
    end
  end

  describe '#process' do
    it_behaves_like 'an activity that creates an alert' do
      let(:title) { '⚠️ Alert: Verification needed' }
      let(:body) do
        "Micro deposits have posted so it's time to verify your linked account."
      end
      let(:meta) { event.meta.merge(grouping: 'counterparties') }
    end

    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { '⚠️ Alert: Verification needed' }
      let(:body) do
        "Micro deposits have posted so it's time to verify your linked account."
      end
      let(:meta) do
        event.meta.merge(
          alert_id: alert.id,
          grouping: 'counterparties',
          team_id: account.team.id
        )
      end
      let(:no_rollup) { true }
      let(:priority) { 'high' }
    end

    it 'returns false if the counterparty cant be located or doesnt belong to the user' do
      subject
      AccessibleCounterparty.delete_all
      expect(PushNotifications::Creator).to_not receive(:new)
      expect(subject.process).to eq false
    end

    it 'returns false if the counterparty is already verified' do
      counterparty.update(plaid_verification_status: 'manually_verified')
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
