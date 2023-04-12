require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::Cards do
  let(:admin) { create(:admin) }
  let(:account) { create(:account) }
  let(:user) { account.users.first }

  let(:context) { { current_admin: admin } }
  let(:subject) do
    described_class.new(object: nil, field: nil, context: context)
  end
  let(:resolve) { subject.resolve(user_ids: [user.id]) }

  let!(:card) do
    create(
      :card,
      account: account,
      user: user,
      status: 'active',
      tp_id: 'abc123',
      bank_client: 'fbo'
    )
  end

  describe '#resolve' do
    context 'without an authenticated admin' do
      it 'returns an empty response' do
        expect(
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve(user_ids: [user.id])
        ).to eq nil
      end
    end

    context 'with an authenticated admin' do
      it 'returns cards associated with the filtering params' do
        expect(resolve).to eq [card]
      end

      it 'returns nil if the filter is invalid' do
        expect(
          described_class
            .new(object: nil, context: context, field: nil)
            .resolve(user_ids: [user.id], filter: 'invalid')
        ).to eq nil
      end

      it 'calls the Cards::Finder service' do
        expect(Cards::Finder).to receive(:new)
          .with(user_ids: [user.id], filter: 'all', account_id: account.id)
          .and_call_original
        described_class
          .new(object: nil, context: context, field: nil)
          .resolve(user_ids: [user.id], account_id: account.id)
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
      query adminCards($userIds: [ID!]!) {
        adminCards(userIds: $userIds) {
          id
          utilization {
            limitAmountInCents
            velocity
            percUtilized
            remainingVelocity
          }
        }
      }
    GRAPHQL

    context 'card type' do
      let(:response) do
        query(
          query_string,
          variables: {
            user_ids: [user.id]
          },
          context: context
        )
      end

      it 'should return the expected response' do
        expect(response.data['adminCards'][0]).to eq(
          {
            id: card.id.to_s,
            utilization: {
              'limitAmountInCents' => 10000_00,
              'velocity' => 0,
              'percUtilized' => 0,
              'remainingVelocity' => 10000_00
            }
          }.stringify_keys
        )
      end
    end
  end
end
