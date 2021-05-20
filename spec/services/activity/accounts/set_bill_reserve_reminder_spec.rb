require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Accounts::SetBillReserveReminder do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:event) do
    ActivityEvent.new(user: user, event: 'set_bill_reserve_reminder')
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe 'constants' do
    it 'has the correct value for EVENT' do
      expect(described_class::EVENT).to eq 'set_bill_reserve_reminder'
    end
  end

  describe '#process' do
    it_behaves_like 'an activity that creates an alert' do
      let(:title) { '💡 Zeta Insider Tip: Let’s Prep' }
      let(:body) { 'Get ahead of the game and set up your Bill Reserve now' }
      let(:meta) { { grouping: 'bill_reserve' } }
    end

    context 'presents a different greeting depending on the day' do
      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { '💡 Zeta Insider Tip: Let’s Prep' }
        let(:body) { 'Get ahead of the game and set up your Bill Reserve now' }
        let(:meta) { { grouping: 'bill_reserve', alert_id: alert.id } }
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
