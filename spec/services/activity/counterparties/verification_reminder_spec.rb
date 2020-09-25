require 'rails_helper'

RSpec.describe Activity::Counterparties::VerificationReminder do
  let!(:user) { create(:user) }
  let(:counterparty) do
    create(
      :counterparty,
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
        Activity::Counterparties::VerificationReminder::EVENT
      ).to eq 'link_micro_deposits'
    end
  end

  describe '#process' do
    it 'creates a push notification to the user' do
      creator =
        PushNotifications::Creator.new(
          user: user, title: '', body: '', event: ''
        )
      expect(creator).to receive(:create)
      expect(PushNotifications::Creator).to receive(:new).with(
        user: user,
        title: 'Finish linking your account',
        body:
          'Check your Chase for two small deposits and enter the amounts in Zeta.',
        event: Activity::Counterparties::VerificationReminder::EVENT,
        meta: { 'id' => counterparty.id, grouping: 'counterparties' }
      ).and_return creator
      subject.process
    end

    it 'returns false if the counterparty cant be located or doesnt belong to the user' do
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
