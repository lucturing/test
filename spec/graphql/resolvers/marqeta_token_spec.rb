require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::MarqetaToken do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:card) do
    create(
      :card,
      user: user, account: account, tp_id: 'hello', bank_client: 'fbo'
    )
  end
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'unauthenticated user' do
      it 'returns nil if there is no user' do
        expect(
          described_class.new(object: nil, context: {}, field: nil).resolve(
            id: card.id
          )
        ).to eq nil
      end
    end

    context 'authenticated user' do
      it 'returns nil if the card doesnt exist' do
        expect(subject.resolve(id: 123)).to eq nil
      end

      it 'returns nil if the card isnt the current users' do
        card.update(user: create(:user))
        expect(subject.resolve(id: card.id)).to eq nil
      end

      it 'returns the ID from vault if queried' do
        expect_any_instance_of(Vault::Interfaces::Treasury::Card).to receive(
          :get_marqeta_token
        ).with(id: card.tp_id).and_return(
          Vault::Responses::TreasuryPrime.new(
            OpenStruct.new(body: { data: { token: 'it me' } }.to_json)
          )
        )
        expect(subject.resolve(id: card.id)).to eq 'it me'
      end

      it 'returns nil if vault doesnt have a response' do
        expect_any_instance_of(Vault::Interfaces::Treasury::Card).to receive(
          :get_marqeta_token
        ).with(id: card.tp_id).and_return(
          Vault::Responses::TreasuryPrime.new(OpenStruct.new(body: {}.to_json))
        )
        expect(subject.resolve(id: card.id)).to eq nil
      end
    end
  end

  describe 'integration' do
    let(:query_string) do
      <<-GRAPHQL
        query marqetaToken($id: ID!) {
          marqetaToken(id: $id)
        }
      GRAPHQL
    end

    context 'resolve' do
      let(:response) do
        query(query_string, variables: { id: card.id }, context: ctx)
      end

      before do
        expect_any_instance_of(Vault::Interfaces::Treasury::Card).to receive(
          :get_marqeta_token
        ).with(id: card.tp_id).and_return(
          Vault::Responses::TreasuryPrime.new(
            OpenStruct.new(body: { data: { token: 'it me' } }.to_json)
          )
        )
      end

      it 'returns the expected response' do
        expect(response.data['marqetaToken']).to eq 'it me'
      end
    end
  end
end
