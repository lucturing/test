require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreateCounterparties do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let!(:partner) { account.users.last }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:account_data) do
    {
      "id": 'lEPk9BWmqqhv5ePy1VMVSKrGVwXLZrHZeqlEr',
      "mask": '0000',
      "name": 'Plaid Checking',
      "subtype": 'checking',
      "type": 'depository',
      "verification_status": 'pending_automatic_verification'
    }
  end
  let(:params) do
    {
      "account": {
        "id": 'lEPk9BWmqqhv5ePy1VMVSKrGVwXLZrHZeqlEr',
        "mask": '0000',
        "name": 'Plaid Checking',
        "subtype": 'checking',
        "type": 'depository',
        "verification_status": 'pending_automatic_verification'
      },
      "account_id": 'lEPk9BWmqqhv5ePy1VMVSKrGVwXLZrHZeqlEr',
      "accounts": [account_data],
      "institution": {
        "institution_id": 'ins_109512', "name": 'Houndstooth Bank'
      },
      "link_session_id": '51c92284-259f-4880-a5b1-2632ad4fbd10',
      "public_token": 'public-sandbox-940bfab7-29bd-4ac6-9c94-d11e48e9ff40'
    }
  end
  let(:json_string) { params.to_json }

  before do
    allow_any_instance_of(PlaidApi::TokenExchanger).to receive(
      :exchange_public_token
    ).and_return '1234'
    allow_any_instance_of(
      PlaidApi::LinkCounterpartyHandler
    ).to receive_message_chain(:webhook_api, :update).and_return (
                                                             {
                                                               'item' => {
                                                                 'item_id' =>
                                                                   '1234'
                                                               }
                                                             }
                                                           )
    allow_any_instance_of(HiddenTemple::Counterparty).to receive(
      :online?
    ).and_return false
  end

  describe '#resolve' do
    it 'requires a metadata argument' do
      expect { subject.resolve }.to raise_error ArgumentError
      expect { subject.resolve(metadata_json: json_string) }.to_not raise_error
    end

    it 'returns an error response if the user isnt signed in' do
      response =
        described_class.new(object: nil, field: nil, context: {}).resolve(
          metadata_json: json_string
        )
      expect(response.counterparties).to be_empty
      expect(response.errors).to eq [
           { path: %w[attributes user], message: 'must be signed in' }
         ]
    end

    it 'returns the expected response of errors and counterparties for a provided account' do
      response =
        subject.resolve(metadata_json: json_string, account_id: account.id)
      expect(response.errors).to be_empty
      expect(response.counterparties).to_not be_empty
      expect(response.counterparties.first).to be_a Counterparty
    end

    it 'assumes the account if not provided' do
      response = subject.resolve(metadata_json: json_string)
      expect(response.errors).to be_empty
      expect(response.counterparties).to_not be_empty
      expect(response.counterparties.first.account).to eq account
    end

    it 'returns the counterparties with expected attributes' do
      response = subject.resolve(metadata_json: json_string)
      c = response.counterparties.first
      expect(c.persisted?).to be true
      expect(c.plaid_access_token).to be_present
    end
  end

  describe 'integration' do
    let(:mutation_string) do
      <<-GRAPHQL
      mutation createCounterparties($input: CreateCounterpartiesInput!) {
        createCounterparties(input: $input) {
          counterparties {
            id
            name
            mask
            accountType
            nameOnAccount
            creator {
              id
            }
            usable
            plaidVerificationStatus
          }
        }
      }
      GRAPHQL
    end

    let(:response) do
      mutation(
        mutation_string,
        variables: { input: { metadata_json: json_string } }, context: ctx
      )
    end

    it 'should return the expected response' do
      counterparties =
        response.data.dig('createCounterparties', 'counterparties')
      counterparty = counterparties.first
      expect(counterparty).to be_present
      expect(counterparty['name']).to eq 'Plaid Checking'
      expect(counterparty['id']).to_not eq nil
      expect(counterparty['accountType']).to eq 'checking'
      expect(counterparty['mask']).to eq '0000'
      expect(counterparty['creator']['id']).to eq user.id.to_s
      expect(counterparty['usable']).to eq false
      expect(
        counterparty['plaidVerificationStatus']
      ).to eq 'pending_automatic_verification'
    end
  end
end
