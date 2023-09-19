require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Card do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:card) { create(:card, account: account, user: user) }

  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve(id: card.id)
        ).to eq nil
      end
    end

    context 'with an authenticated user' do
      it 'returns the card if a user has access' do
        expect(subject.resolve(id: card.id)).to eq card
      end
    end
  end

  describe 'integration' do
    let!(:token) do
      create(
        :digital_wallet_token,
        card: card,
        device_name: 'iPhone',
        token_requestor_name: 'apple_pay',
        status: 'active',
        device_type: 'mobile',
        device_location: 'home',
        api_response: {
          'id' => '123',
          'device' => {
            'device_id' => '123',
            'location' => 'home',
            'name' => 'iPhone',
            'type' => 'mobile'
          },
          'created_at' => '2021-01-01',
          'updated_at' => '2021-01-01'
        }
      )
    end

    let(:query_string) { <<-GRAPHQL }
        query card($id: ID!) {
          card(id: $id) {
            id
            pan
            shippingStatus
            arrivalRangeStart
            arrivalRangeEnd
            digitalWalletTokens {
              apiResponse
              deviceId
              deviceLocation
              deviceName
              deviceType
              fulfillment
              id
              network
              panReferenceId
              service
              status
              tokenPanLast4
              tokenReferenceId
              tokenRequestorId
              tokenRequestorName
            }
          }
        }
      GRAPHQL

    context 'account type' do
      before do
        expect_any_instance_of(Card).to receive(:pan).and_return '1234567890'
      end

      let(:response) do
        query(query_string, variables: { id: card.id }, context: context)
      end

      it 'should return the expected response' do
        expect(response.data['card']).to match(
          'id' => card.id.to_s,
          'pan' => '1234567890',
          'shippingStatus' => 'ordered',
          'arrivalRangeStart' => a_string_matching(/\d{4}-\d{2}-\d{2}/),
          'arrivalRangeEnd' => a_string_matching(/\d{4}-\d{2}-\d{2}/),
          'digitalWalletTokens' => [
            {
              'apiResponse' => token.api_response,
              'deviceId' => token.device_id,
              'deviceLocation' => token.device_location,
              'deviceName' => token.device_name,
              'deviceType' => token.device_type,
              'fulfillment' => token.fulfillment,
              'id' => token.id.to_s,
              'network' => token.network,
              'panReferenceId' => token.pan_reference_id,
              'service' => 'Apple Pay',
              'status' => token.status,
              'tokenPanLast4' => token.token_pan_last4,
              'tokenReferenceId' => token.token_reference_id,
              'tokenRequestorId' => token.token_requestor_id,
              'tokenRequestorName' => token.token_requestor_name
            }
          ]
        )
      end
    end
  end
end
