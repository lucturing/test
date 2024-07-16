require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::UpdateDigitalWalletToken, :include_vault_client do
  let(:card) do
    create(
      :card,
      status: token_status,
      tp_id: 'abc123',
      bank_client: 'fbo'
    )
  end
  let(:token) do
    create(
      :digital_wallet_token,
      card:,
      status: token_status
    )
  end
  let(:token_status) { 'active' }

  let(:ctx) { { current_user: card.user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(id: token.id, status: 'active')).to eq OpenStruct
          .new(
            card: nil,
            errors: [
              { path: %w[attributes user], message: 'must be signed in' }
            ]
          )
      end
    end

    context 'with an authenticated user' do
      it 'updates the status' do
        expect { subject.resolve(id: token.id, status: 'terminated') }.to(
          change { token.reload.status }.from('active').to('terminated')
        )
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation editCard($input: EditCardInput!) {
        editCard(input: $input) {
          card {
            id
            status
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
        mutation_string,
        variables: {
          input: {
            id: card.id,
            status: 'active'
          }
        },
        context: ctx
      )
    end

    before do
      allow_any_instance_of(Vault::Interfaces::Treasury::Card).to receive(
        :update
      )
        .with(id: card.tp_id, params: { status: 'active' })
        .and_return(
          Vault::Responses::Generic.new(
            OpenStruct.new(body: { id: card.tp_id, status: 'active' }.to_json)
          )
        )
    end

    it 'should return the expected response' do
      c = response.data.dig('editCard', 'card')
      expect(c['id']).to eq card.id.to_s
      expect(c['status']).to eq 'active'
    end
  end
end
