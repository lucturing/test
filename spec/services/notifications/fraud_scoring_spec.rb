require 'rails_helper'

RSpec.describe Notifications::FraudScoring do
  before { described_class.init }

  describe 'subscription to Notifications::Event::FRAUD_DATA_UPDATE' do
    let(:user) { create(:user) }

    it 'triggers a subscription update on conversations' do
      expect(Risk::UserScorer::UpserterJob).to receive(:perform_later)
        .with(id: user.id)
        .and_call_original

      Notifications::Event.instrument(
        Notifications::Event::FRAUD_DATA_UPDATE,
        user_id: user.id
      )
    end
  end
end
