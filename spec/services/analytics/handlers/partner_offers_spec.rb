require 'rails_helper'

RSpec.describe Analytics::Handlers::PartnerOffers do
  let(:user) { create(:user) }
  let(:offer) { create(:partner_offer) }
  let(:event) do
    create(
      :analytics_event,
      name: 'partner-offers-interaction',
      data: {
        id: offer.id
      },
      source: 'ios',
      target: 'system',
      user: user
    )
  end

  let(:subject) { described_class.new(analytics_event: event) }

  describe '#new' do
    it 'expects an event' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#name_matches?' do
    it 'returns true if the event name includes partner-offer' do
      expect(subject.name_matches?).to eq true
    end

    it 'returns false if the event name does not include partner-offer' do
      event.name = 'no-match'
      expect(subject.name_matches?).to eq false
    end
  end

  describe '#process' do
    it 'does nothing if the name doesnt match' do
      expect(subject).to receive(:name_matches?).and_return false
      expect { subject.process }.to_not change(PartnerOfferAnalytic, :count)
    end

    it 'creates a partner offer analytic' do
      expect { subject.process }.to change(PartnerOfferAnalytic, :count).by(1)
      expect(subject.result.user_id).to eq user.id
      expect(subject.result.name).to eq event.name
      expect(subject.result.partner_offer_id).to eq offer.id
    end
  end
end
