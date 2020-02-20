require 'rails_helper'

RSpec.describe Activity::Cards::Activated do
  let!(:user) { create(:user) }
  let(:account) { create(:account, user: user)}
  let(:card) { create(:card, account: account) }
  let(:event) { ActivityEvent.new(user: user, event: 'card_activated', meta: { card_id: card.id }) }
  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    it 'creates an alert for the user if they dont have a matching one for that card' do
      expect{ subject.process }.to change(Alert, :count).by(1)
      alert = user.reload.alerts.last
      expect(alert.title).to eq 'Wahoo! Your card is activated and ready to use.'
      expect(alert.event).to eq Activity::Cards::Activated::EVENT
      expect(alert.meta).to eq({ 'card_id' => card.id })
    end

    it 'doesnt create a funding alert if the user already has been alerted' do
      expect{ subject.process }.to change(Alert, :count).by(1)
      expect{ subject.process }.to_not change(Alert, :count)
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end