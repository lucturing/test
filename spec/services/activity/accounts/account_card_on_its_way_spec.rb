require 'rails_helper'

RSpec.describe Activity::Accounts::AccountCardOnItsWay do
  let!(:user) { create(:user) }
  let(:event) do
    ActivityEvent.new(user: user, event: 'account_card_on_its_way')
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    it 'creates an alert for the user' do
      expect { subject.process }.to change(Alert, :count).by(1)
      alert = user.reload.alerts.last
      expect(alert.title).to eq 'Your cards are on their way'
      expect(alert.event).to eq Activity::Accounts::AccountCardOnItsWay::EVENT
      expect(
        alert.subtitle
      ).to eq 'Look out for a green envelope over the next 7 days.'
      expect(alert.expires_at).to_not eq nil
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
