require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::RecordApplePayToken do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:card) { create(:card, account: account, user: user, tp_id: 'abc_123') }

  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:resolve) do
    subject.resolve(
      card_id: card.id,
      device_type: 'mobile_phone',
      provisioning_app_version: '4.0.9',
      certificates: %w[abc 123],
      nonce: 'youreanonce',
      nonce_signature: 'Kevin L. Hopkins'
    )
  end

  let(:tp_response) do
    Vault::Responses::TreasuryPrime.new(
      OpenStruct.new(
        status: 200,
        body: {
          card_id: 'abc_123',
          encrypted_pass_data: 'encrypted',
          activation_data: 'activation',
          ephemeral_public_key: 'spooky'
        }.to_json
      )
    )
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(
          described_class
            .new(object: nil, context: ctx, field: nil)
            .resolve(
              card_id: card.id,
              device_type: 'mobile_phone',
              provisioning_app_version: '4.0.9',
              certificates: %w[abc 123],
              nonce: 'youreanonce',
              nonce_signature: 'Kevin L. Hopkins'
            )
        ).to eq OpenStruct.new(
             tokens: nil,
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with an authenticated user' do
      context 'for valid params' do
        before do
          expect(Vault::Client).to receive_message_chain(
              :new,
              :digital_wallet_api,
              :provision_apple
            )
            .with(
              id: card.tp_id,
              device_type: 'mobile_phone',
              provisioning_app_version: '4.0.9',
              certificates: %w[abc 123],
              nonce: 'youreanonce',
              nonce_signature: 'Kevin L. Hopkins'
            )
            .and_return(tp_response)
        end
        it 'returns the expected object' do
          response = resolve
          expect(response).to eq OpenStruct.new(
               tokens: tp_response.data,
               errors: []
             )
        end
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation recordApplePayToken($input: RecordApplePayTokenInput!) {
          recordApplePayToken(input: $input) {
            tokens {
              cardId
              encryptedPassData
              activationData
              ephemeralPublicKey
            }
          }
        }
      GRAPHQL

    let(:response) do
      mutation(
        query_string,
        variables: {
          input: {
            card_id: card.id,
            device_type: 'mobile_phone',
            provisioning_app_version: '4.0.9',
            certificates: %w[abc 123],
            nonce: 'youreanonce',
            nonce_signature: 'Kevin L. Hopkins'
          }
        },
        context: {
          current_user: user
        }
      )
    end

    before do
      expect(Vault::Client).to receive_message_chain(
          :new,
          :digital_wallet_api,
          :provision_apple
        )
        .with(
          id: card.tp_id,
          device_type: 'mobile_phone',
          provisioning_app_version: '4.0.9',
          certificates: %w[abc 123],
          nonce: 'youreanonce',
          nonce_signature: 'Kevin L. Hopkins'
        )
        .and_return(tp_response)
    end

    it 'should return the expected response' do
      r = response.data['recordApplePayToken']
      expect(r['tokens']['cardId']).to eq card.tp_id
      expect(r['tokens']['encryptedPassData']).to eq 'encrypted'
      expect(r['tokens']['activationData']).to eq 'activation'
      expect(r['tokens']['ephemeralPublicKey']).to eq 'spooky'
    end
  end
end
