require 'rails_helper'

RSpec.describe Cards::UtilizationQuery do
  let!(:user) { create :user, :with_partner }
  let(:account) do
    create(:account, :miser, owners: [user, user.onboarding_partner])
  end
  let(:card) { create :card, user: user, account: account }

  subject { described_class.new(card: card) }

  before do
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch)
      .with('CARD_LIMIT_RESTRICTIONS', false)
      .and_return('true')
  end

  describe '#result' do
    it 'returns defaults when limit restrictions dont exist' do
      expect(subject.result).to have_attributes(
        limit_amount_in_cents: described_class::DEFAULT_CARD_LIMIT_IN_CENTS,
        velocity: 0,
        utilization: 0.0,
        remaining_velocity: described_class::DEFAULT_CARD_LIMIT_IN_CENTS
      )
    end

    context '$0 limit' do
      let!(:lr) do
        create :limit_restriction,
               limited_object: card,
               amount_in_cents: 0,
               period: :day
      end
      it 'returns defaults when limit restrictions dont exist' do
        expect(subject.result).to have_attributes(
          limit_amount_in_cents: 0,
          velocity: 0,
          utilization: 0.0,
          remaining_velocity: 0,
          actual_limit_amount_in_cents: 0
        )
      end
    end
  end
end
