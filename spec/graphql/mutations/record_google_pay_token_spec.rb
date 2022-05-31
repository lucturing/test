require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::RecordGooglePayToken do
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
      wallet_account_id: 'youreanonce',
      device_id: 'onetwothree'
    )
  end

  let(:tp_response) do
    Vault::Responses::TreasuryPrime.new(
      OpenStruct.new(
        status: 200,
        body: {
          card_id: 'abc_123',
          device_type: 'mobile_phone',
          provisioning_app_version: '4.0.9',
          push_tokenize_request_data: {
            display_name: 'Visa Card',
            last_digits: '1234',
            network: 'Visa',
            token_service_provider: 'TOKEN_PROVIDER_VISA',
            opaque_payment_card: 'onetwothree',
            user_address: {
              name: 'George Washington',
              address1: '1 Pennsylvania Avenue',
              address2: 'Oval Office',
              city: 'Washington DC',
              state: 'DC',
              postal_code: '00001',
              country: 'US',
              phone: '0000000001'
            }
          }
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
              wallet_account_id: 'youreanonce',
              device_id: 'onetwothree'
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
              :provision_google
            )
            .with(
              id: card.tp_id,
              device_type: 'mobile_phone',
              provisioning_app_version: '4.0.9',
              wallet_account_id: 'youreanonce',
              device_id: 'onetwothree'
            )
            .and_return(tp_response)
        end
        it 'returns the expected object' do
          response = resolve
          expect(response).to eq OpenStruct.new(
               tokens: {
                 display_name: 'Visa Card',
                 last_digits: '1234',
                 network: 'Visa',
                 token_service_provider: 'TOKEN_PROVIDER_VISA',
                 opaque_payment_card: 'onetwothree',
                 user_address: {
                   name: 'George Washington',
                   street_line_1: '1 Pennsylvania Avenue',
                   street_line_2: 'Oval Office',
                   city: 'Washington DC',
                   state: 'DC',
                   postal_code: '00001',
                   country: 'US',
                   phone: '0000000001'
                 }
               },
               errors: []
             )
        end
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation recordGooglePayToken($input: RecordGooglePayTokenInput!) {
          recordGooglePayToken(input: $input) {
            tokens {
              displayName
              lastDigits
              network
              tokenServiceProvider
              opaquePaymentCard
              userAddress {
                name
                streetLine1
                streetLine2
                city
                state
                postalCode
                country
                phone
              }
            }
            errors {
              path
              message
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
            wallet_account_id: 'youreanonce',
            device_id: 'onetwothree'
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
          :provision_google
        )
        .with(
          id: card.tp_id,
          device_type: 'mobile_phone',
          provisioning_app_version: '4.0.9',
          wallet_account_id: 'youreanonce',
          device_id: 'onetwothree'
        )
        .and_return(tp_response)
    end

    it 'should return the expected response' do
      r = response.data['recordGooglePayToken']['tokens']
      expect(r).to eq(
        {
          displayName: 'Visa Card',
          lastDigits: '1234',
          network: 'Visa',
          tokenServiceProvider: 'TOKEN_PROVIDER_VISA',
          opaquePaymentCard: 'onetwothree',
          userAddress: {
            name: 'George Washington',
            streetLine1: '1 Pennsylvania Avenue',
            streetLine2: 'Oval Office',
            city: 'Washington DC',
            state: 'DC',
            postalCode: '00001',
            country: 'US',
            phone: '0000000001'
          }.stringify_keys
        }.stringify_keys
      )
    end
  end
end
