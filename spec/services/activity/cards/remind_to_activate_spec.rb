require 'rails_helper'

RSpec.describe Activity::Cards::RemindToActivate do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:card) { create(:card, account: account) }
  let(:event) do
    ActivityEvent.new(
      user: user, event: 'card_awaiting_activation', meta: { id: card.id }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe 'contants' do
    it 'has the correct value for EVENT' do
      expect(
        Activity::Cards::RemindToActivate::EVENT
      ).to eq 'card_awaiting_activation'
    end
  end

  describe '#process' do
    it 'creates a push notification to the user' do
      allow(CardMailer).to receive_message_chain(:remind_to_activate, :deliver)
      creator =
        PushNotifications::Creator.new(
          user: user, title: '', body: '', event: ''
        )
      expect(creator).to receive(:create)
      expect(PushNotifications::Creator).to receive(:new).with(
        user: user,
        title: 'Activate your Zeta Card',
        body: "We're here to make your life easier",
        event: Activity::Cards::RemindToActivate::EVENT,
        no_rollup: true,
        meta: { 'id' => card.id, grouping: 'overview' }
      ).and_return creator
      subject.process
    end

    it 'delivers the activation email to the user' do
      mailer_obj = CardMailer.remind_to_activate(user: user, card: card)
      expect(mailer_obj).to receive(:deliver)
      expect(Card).to receive(:find).with(card.id).and_return card
      expect(CardMailer).to receive(:remind_to_activate).with(
        user: user, card: card
      ).and_return mailer_obj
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
