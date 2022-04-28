require 'rails_helper'

RSpec.describe Canary::Monitors::Cards::LimitSyncChecker do
  let!(:card) do
    create :card, :virtual, :activated, :with_limit, daily_limit: 100_00
  end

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
      it 'creates an error message' do
        expect { subject.process }.to change { ErrorLog.count }.by(1)
        expect(ErrorLog.last).to have_attributes(
          message: 'Limit Restrictions have not propagated to TP',
          data: {
            'ids' => [limit_restriction.id]
          }
        )
      end
    end

    context 'no card provided' do
      subject { described_class.new }

      let(:all_synced_up) do
        create :card, :virtual, :activated, :with_limit, daily_limit: 100_00
      end
      let(:another_unsynced) do
        create :card, :virtual, :activated, :with_limit, daily_limit: 100_00
      end
      let(:other_limit_restriction) do
        another_unsynced.limit_restrictions.first
      end

      before do
        limit_restriction.update(
          amount_in_cents: 300_00,
          last_synced_at: 1.day.ago
        )
        other_limit_restriction.update(
          amount_in_cents: 200_00,
          last_synced_at: 1.hour.ago
        )
      end

      it 'checks all limit restrictions for cards' do
        expect { subject.process }.to change { ErrorLog.count }.by(1)
        expect(ErrorLog.last).to have_attributes(
          message: 'Limit Restrictions have not propagated to TP',
          data: {
            'ids' => [limit_restriction.id, other_limit_restriction.id].sort
          }
        )
      end
    end
  end
end
