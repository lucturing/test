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
    let(:query_string) { <<-GRAPHQL }
        query card($id: ID!) {
          card(id: $id) {
            id
            pan
            shippingStatus
            arrivalRangeStart
            arrivalRangeEnd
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
          'arrivalRangeEnd' => a_string_matching(/\d{4}-\d{2}-\d{2}/)
        )
      end
    end
  end
end
