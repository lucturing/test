require 'rails_helper'

RSpec.describe Fraud::AssessTransferRisk, :include_vault_client do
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
    # disabled 1/5/2023
    # it 'does not process a credit transfer' do
    #   expect(described_class.new(transfer: credit_ach).process).to be false
    # end

    # it 'does not process a non-ACH transfer' do
    #   expect(described_class.new(transfer: internal_book).process).to be false
    # end

    # context 'counterparty info cannot be loaded' do
    #   let!(:counterparty_get_response) do
    #     Vault::Responses::TreasuryPrime.new(
    #       OpenStruct.new(status: 500, body: { oh: :no }.to_json)
    #     )
    #   end

    #   it 'does not process' do
    #     expect(described_class.new(transfer: debit_ach).process).to be false
    #   end
    # end

    # it 'sends the correct information to the API', :mock_sardine do
    #   external_key =
    #     debit_ach.from.external_key_for(client: account.bank_client)

    #   expect(vault_client.sardine_customer_api).to receive(
    #       :submit_transaction_data
    #     )
    #     .with(
    #       params: {
    #         session_key: a_valid_uuid,
    #         user_id: debit_ach.creator.id,
    #         tin: debit_ach.creator.profile.ssn_token,
    #         first_name:
    #           debit_ach.creator.profile.legal_first_name ||
    #             debit_ach.creator.first_name,
    #         last_name: debit_ach.creator.last_name,
    #         date_of_birth: debit_ach.creator.profile.date_of_birth,
    #         street1: debit_ach.creator.profile.street_address_1,
    #         street2: debit_ach.creator.profile.street_address_2,
    #         city: debit_ach.creator.profile.city,
    #         state_abbrev: debit_ach.creator.profile.state,
    #         zipcode: debit_ach.creator.profile.zipcode,
    #         email_verified?: false,
    #         email: debit_ach.creator.email,
    #         phone_number:
    #           "+1#{debit_ach.creator.phone_number.gsub(/\D+/i, '')}",
    #         phone_verified?: false,
    #         created_at: debit_ach.created_at,
    #         transaction_id: debit_ach.id,
    #         amount_in_cents: debit_ach.amount_in_cents,
    #         from_account_number: '123456789',
    #         from_routing_number: '987654321',
    #         from_account_type: 'checking',
    #         from_account_balance: debit_ach.from.last_current_balance,
    #         from_account_id: debit_ach.from.plaid_account_id,
    #         from_account_id_source: 'plaid',
    #         to_account_number: account.account_number,
    #         to_routing_number: account.routing_number,
    #         to_account_type: 'other',
    #         to_account_balance: account.last_current_balance,
    #         to_account_id: account.id,
    #         to_account_id_source: 'zeta',
    #         mailing_city: nil,
    #         mailing_state_abbrev: nil,
    #         mailing_street1: nil,
    #         mailing_street2: nil,
    #         mailing_zipcode: nil
    #       }
    #     )
    #     .and_return(expected_sardine_customer_response)
    #   described_class.new(transfer: debit_ach).process
    # end

    # context 'API success', :mock_sardine do
    #   it 'creates a risk datum record for this transfer' do
    #     expect { described_class.new(transfer: debit_ach).process }.to change {
    #       debit_ach.risk_datum.count
    #     }.by(1)

    #     expect(debit_ach.risk_datum.last).to have_attributes(
    #       source: debit_ach,
    #       result: expected_sardine_customer_response.data.to_h.as_json,
    #       system: 'sardine'
    #     )
    #   end
    # end

    # context 'API failure', :mock_sardine do
    #   let(:expected_sardine_customer_response) do
    #     Vault::Responses::Sardine.new(
    #       OpenStruct.new({ status: 500, body: { oh: :no } })
    #     )
    #   end

    #   it 'creates an error log' do
    #     expect {
    #       described_class.new(transfer: debit_ach).process
    #     }.to_not change { debit_ach.risk_datum.count }

    #     expect(ErrorLog.last).to have_attributes(
    #       location: "#{described_class}#process",
    #       message: 'Unable to retrieve risk assessment from Sardine API.',
    #       source: debit_ach,
    #       data: {
    #         'data' => {
    #           'oh' => 'no'
    #         },
    #         'status' => 500
    #       }
    #     )
    #   end
    # end
  end
end
