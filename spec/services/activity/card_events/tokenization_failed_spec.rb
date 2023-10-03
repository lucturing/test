require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::CardEvents::TokenizationFailed do
  let(:account) { create(:account) }
  let(:user_team) { account.team }
  let!(:user) { account.users.first }
  let(:card) do
    create(:card, account: account, name: 'Virtual Card 7', last_four: 1234)
  end
  let(:digital_wallet_token) do
    create(:digital_wallet_token, :apple_pay, card: card)
  end
  let!(:card_event) do
    create(
      :card_event,
      :token_activation_request,
      status: 'denied',
      card: card,
      decline_reason: 'Invalid CVV',
      token_reference_id: digital_wallet_token.token_reference_id
    )
  end
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: described_class::EVENT,
      meta: {
        id: digital_wallet_token.id
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  before do
    allow(ENV).to receive(:fetch) do |key, default|
      key == 'DIGITAL_WALLET_NOTIFICATIONS_ENABLED' ? 'true' : default
    end
  end

  describe 'constants' do
    it 'has the correct value for EVENT' do
      expect(described_class::EVENT).to eq 'card_tokenization_failed'
    end
  end

  describe '#process' do
    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { '⚠️ Your card could not be added to a digital wallet' }
      let(:body) do
        'Your physical Joint Zeta card ending in 1234 could not be added to Apple Pay because the CVV was entered incorrectly.'
      end
      let(:meta) do
        event.meta.merge(
          grouping: 'physical_cards',
          card_id: card.id,
          team_id: account.team.id
        )
      end
      let(:team) { user_team }
      let(:priority) { 'high' }
      let(:no_rollup) { true }
    end
  end

  it 'sets card_owner_notified_at' do
    expect { subject.process }.to change {
        digital_wallet_token.reload.card_owner_notified_at
      }
      .from(nil)
      .to(Time)
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
