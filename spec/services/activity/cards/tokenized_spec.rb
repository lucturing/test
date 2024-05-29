require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Cards::Tokenized do
  let(:account) { create(:account) }
  let(:user_team) { account.team }
  let!(:user) { account.users.first }
  let(:card) do
    create(:card, account: account, name: 'Virtual Card 7', last_four: 1234)
  end
  let(:digital_wallet_token) do
    create(:digital_wallet_token, :apple_pay, card: card)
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
      expect(described_class::EVENT).to eq 'card_tokenized'
    end
  end

  describe '#process' do
    it_behaves_like 'an activity that creates an alert' do
      let(:title) { '💳 Your card has been added to a digital wallet' }
      let(:body) do
        'Your physical Joint Zeta card ending in 1234 was successfully added to Apple Pay.'
      end
      let(:meta) { event.meta.merge(grouping: 'cards', card_id: card.id) }
      let(:team) { user_team }
    end
  end

  it 'sends an email' do
    expect(CardMailer).to receive(:added_to_wallet)
      .with(user: user, digital_wallet_token: digital_wallet_token)
      .and_call_original

    subject.process
  end

  it 'sets card_owner_notified_at' do
    expect { subject.process }.to change {
        digital_wallet_token.reload.card_owner_notified_at
      }
      .from(nil)
      .to(Time)
  end

  context 'with a companion card' do
    let(:card) do
      create(
        :card,
        account: account,
        name: 'Virtual Card 7',
        last_four: 1234,
        companion: create(:companion, host_user: user, account: account)
      )
    end
    it 'does not send an alert' do
      expect { subject.process }.to_not(change { Alert.count })
    end

    it 'sends an email' do
      expect(CompanionMailer).to receive(:card_added_to_wallet)
        .with(
          user: user,
          card: card,
          digital_wallet_token: digital_wallet_token
        )
        .and_call_original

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
