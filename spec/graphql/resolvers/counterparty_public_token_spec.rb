require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::CounterpartyPublicToken do
  let!(:user) { create(:user) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let!(:counterparty) do
    create(
      :counterparty,
      creator_id: user.id, name: 'Hooah', plaid_access_token: '4321'
    )
  end
  let(:pt) { '1234' }
  let(:plaid_client) { PlaidApi::Base.new.client.link_token }
  before do
    AccessibleCounterparty.create(
      user: user, counterparty: counterparty, added_by_id: user.id
    )
  end

  context 'user is not signed in' do
    let(:ctx) { { current_user: nil } }

    it 'returns an error response' do
      expect(subject.resolve(id: counterparty.id)).to eq nil
    end
  end

  context 'with an authenticated user' do
    context 'without including deleted counterparties' do
      it 'returns tokens for the counterparty', focus: true do
        expect(plaid_client).to receive(:create).with(
          user: { client_user_id: user.id.to_s },
          client_name: 'AskZeta',
          products: %w[auth],
          country_codes: %w[US],
          language: 'en',
          webhook: '',
          access_token: '4321'
        ).and_return({ 'link_token' => pt })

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
        expect(client).to receive(:create).with(
          user: { client_user_id: user.id.to_s },
          client_name: 'AskZeta',
          products: %w[auth],
          country_codes: %w[US],
          language: 'en',
          webhook: '',
          access_token: '4321'
        ).and_return({ 'link_token' => pt })

        token = response.data['counterpartyPublicToken']
        expect(token).to eq pt
      end
    end
  end
end
