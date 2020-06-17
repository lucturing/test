require 'rails_helper'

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
    it 'creates a push notification to the user' do
      creator =
        PushNotifications::Creator.new(
          user: user, title: '', body: '', event: ''
        )
      expect(creator).to receive(:create)
      expect(PushNotifications::Creator).to receive(:new).with(
        user: user,
        title: 'Ready to rumble?',
        body:
          'Use your Zeta 💳 for your shared money & let us handle the grunt work.',
        event: Activity::Cards::UseCardReminder::EVENT,
        meta: { 'card_id' => card.id, grouping: 'overview' }
      ).and_return creator
      subject.process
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
