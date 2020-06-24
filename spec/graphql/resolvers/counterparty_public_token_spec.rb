require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::CounterpartyPublicToken do
  let!(:user) { create(:user) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let!(:counterparty) do
    create(:counterparty, creator_id: user.id, name: 'Hooah')
  end
  let(:pt) { '1234' }

  before do
    AccessibleCounterparty.create(
      user: user, counterparty: counterparty, added_by_id: user.id
    )
    allow_any_instance_of(PlaidApi::Auth).to receive(:get_public_token).with(
      access_token: counterparty.plaid_access_token
    ).and_return pt
  end

  context 'user is not signed in' do
    let(:ctx) { { current_user: nil } }

    it 'returns an error response' do
      expect(subject.resolve(id: counterparty.id)).to eq nil
    end
  end

  context 'with an authenticated user' do
    context 'without including deleted counterparties' do
      it 'returns counterparties for the current user' do
        expect(subject.resolve(id: counterparty.id)).to eq pt
      end
    end
  end

  describe 'integration' do
    let(:query_string) do
      <<-GRAPHQL
        query counterpartyPublicToken($id: ID!) {
          counterpartyPublicToken(id: $id)
        }
      GRAPHQL
    end

    context 'CounterpartyPublicToken type' do
      let(:response) do
        query(query_string, variables: { id: counterparty.id }, context: ctx)
      end

      it 'should return the expected response' do
        token = response.data['counterpartyPublicToken']
        expect(token).to eq pt
      end
    end
  end
end
