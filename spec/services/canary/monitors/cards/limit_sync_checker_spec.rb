require 'rails_helper'

RSpec.describe Canary::Monitors::Cards::LimitSyncChecker,
               :include_vault_client do
  let!(:card) { create :card, :virtual, :activated, daily_limit: 100_00 }

  let(:limit_restriction) { card.limit_restrictions.first }

  describe '#process' do
    before do
      limit_restriction.update(
        amount_in_cents: 300_00,
        last_synced_at: 1.day.ago
      )
    end

    context 'card provided' do
      subject { described_class.new(card: card) }
      it 'creates an sre message' do
        allow_any_instance_of(LimitRestriction).to receive(
          :sync
        ).and_return true
        expect(Canary::Escalations::Sre).to receive(:notify)
        subject.process
      end
    end
  end
end
