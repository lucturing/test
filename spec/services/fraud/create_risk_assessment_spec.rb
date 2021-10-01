require 'rails_helper'

RSpec.describe Fraud::CreateRiskAssessment, :include_vault_client do
  describe '#process' do
    let(:account) { create(:account) }
    let(:credit_ach) do
      create :transfer,
             to: create(:counterparty, :ach),
             from: account,
             amount_in_cents: 10_000,
             creator: create(:user)
    end

    let(:internal_book) do
      create :transfer,
             to: account,
             from: create(:goal, account: account),
             amount_in_cents: 10_000,
             creator: create(:user)
    end

    let(:debit_ach) do
      create :transfer,
             to: account,
             from: create(:counterparty, :ach),
             amount_in_cents: 10_000,
             creator: create(:user)
    end

    it 'does not process a credit transfer' do
      expect(described_class.new(transfer: credit_ach).process).to be false
    end

    it 'does not process a non-ACH transfer' do
      expect(described_class.new(transfer: internal_book).process).to be false
    end

    context 'counterparty info cannot be loaded' do
      let!(:counterparty_get_response) do
        Vault::Responses::TreasuryPrime.new(
          OpenStruct.new(status: 500, body: { oh: :no }.to_json)
        )
      end

      it 'does not process' do
        expect(described_class.new(transfer: debit_ach).process).to be false
      end
    end

    it 'sends the correct information to the API', :mock_sardine do
      external_key =
        debit_ach.from.external_key_for(client: account.bank_client)

      expect(vault_client.sardine_risk_api).to receive(:get).with(
        params: {
          session_key: debit_ach.creator.universal_id,
          user_id: debit_ach.creator.id.to_s,
          account_number: '123456789',
          routing_number: '987654321',
          account_type: 'checking',
          transfer_type: 'ACH',
          account_external_id: external_key.token,
          account_external_id_source: external_key.scope,
          transfer_amount: debit_ach.amount_in_cents,
          transfer_created_at: debit_ach.created_at
        }
      )
      described_class.new(transfer: debit_ach).process
    end

    context 'API success', :mock_sardine do
      it 'creates a risk assessment record for this transfer' do
        expect { described_class.new(transfer: debit_ach).process }.to change {
          debit_ach.risk_assessments.count
        }.by(1)

        expect(debit_ach.risk_assessments.last).to have_attributes(
          nsf_score: 80,
          reason:
            'customer has unpaid item(s) with at least one item reported as reserved, auth revoked, not authorized or item ineligible',
          reason_codes: ['UPT']
        )
      end
    end

    context 'API failure', :mock_sardine do
      let(:expected_sardine_risk_response) do
        Vault::Responses::Sardine.new(
          OpenStruct.new({ status: 500, body: { oh: :no } })
        )
      end

      it 'creates an error log' do
        expect {
          described_class.new(transfer: debit_ach).process
        }.to_not change { RiskAssessment.count }

        expect(ErrorLog.last).to have_attributes(
          location: "#{described_class}#process",
          message: 'Unable to retrieve risk assessment from Sardine API.',
          source: debit_ach,
          data: {
            'data' => {
              'oh' => 'no'
            },
            'status' => 500
          }
        )
      end
    end
  end
end
