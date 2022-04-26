require 'rails_helper'

RSpec.describe Limits::Sync do
  let(:card) do
    create(
      :card,
      :virtual,
      :activated,
      :with_limit,
      tp_id: 'abc123',
      daily_limit: daily_limit
    )
  end
  let(:lr) { card.limit_restrictions.find_by(period: :day) }
  let(:daily_limit) { rand(100_00..2500_00) }
  let(:limit_in_dollars) { '%.2f' % (daily_limit / 100.0) }

  subject { described_class.new(limit_restriction: lr) }

  describe '#process', :include_vault_client do
    it 'makes the correct call to TP' do
      expect(vault_client.card_api).to receive(:update).with(
        id: card.tp_id,
        params: {
          card_controls: {
            name: 'daily_spending_limit',
            controls: [
              {
                type: 'spend_limit',
                version: 1,
                amount: limit_in_dollars,
                interval: 'rolling',
                window: 12
              }
            ]
          }
        }
      )
      subject.process
    end

    it 'sets the sync timestamp' do
      expect { subject.process }.to change { lr.reload.last_synced_at }
        .from(nil)
        .to(a_kind_of(Time))
    end

    context 'tp failure' do
      let(:card_create_response) do
        Vault::Responses::TreasuryPrime.new(
          OpenStruct.new(status: 400, body: '{}')
        )
      end

      it 'raises an error' do
        expect { subject.process }.to raise_error(
          described_class::SyncError,
          "Unable to sync limit restriction #{lr.id} to TP"
        )
      end

      it 'does not set the sync timestamp' do
        expect(lr.reload.last_synced_at).to be nil
        expect { subject.process }.to raise_error(described_class::SyncError)
        expect(lr.reload.last_synced_at).to be nil
      end
    end
  end
end
