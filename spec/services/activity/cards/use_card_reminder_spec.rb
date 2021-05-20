require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Cards::UseCardReminder do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:card) { create(:card, account: account) }
  let(:event) do
    ActivityEvent.new(
      user: user, event: 'card_activated', meta: { card_id: card.id }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe 'contants' do
    it 'has the correct value for EVENT' do
      expect(Activity::Cards::UseCardReminder::EVENT).to eq 'use_card_reminder'
    end
  end

  describe '#process' do
    it_behaves_like 'an activity that creates an alert' do
      let(:title) { 'Give your Zeta card some love 💚' }
      let(:body) do
        'Using your Zeta 💳 is an easy way to simplify your joint expenses'
      end
      let(:meta) { event.meta.merge(grouping: 'overview') }
    end

    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { 'Give your Zeta card some love 💚' }
      let(:body) do
        'Using your Zeta 💳 is an easy way to simplify your joint expenses'
      end
      let(:meta) { event.meta.merge(alert_id: alert.id, grouping: 'overview') }
    end

    it 'sends them the reminder to use card email' do
      mail_obj = CardMailer.use_card_reminder(user: user)
      expect(mail_obj).to receive(:deliver)
      expect(CardMailer).to receive(:use_card_reminder).with(
        user: user
      ).and_return mail_obj
      subject.process
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
