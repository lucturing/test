require 'rails_helper'

RSpec.describe Activity::Cards::Unfrozen do
  let!(:user) { create(:user) }
  let(:account) { create(:account, user: user)}
  let(:card) { create(:card, account: account) }
  let(:event) { ActivityEvent.new(user: user, event: 'card_unfrozen', meta: { card_id: card.id }) }
  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    it 'sends an email to the user about their card' do
      mail_obj = CardMailer.unfrozen(user: user, card: card)
      expect(mail_obj).to receive(:deliver)
      expect(Card).to receive(:find).with(card.id).and_return card
      expect(CardMailer).to receive(:unfrozen).with(user: user, card: card).and_return mail_obj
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