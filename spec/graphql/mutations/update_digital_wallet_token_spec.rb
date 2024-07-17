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
      mutation updateDigitalWalletToken($input: UpdateDigitalWalletTokenInput!) {
        updateDigitalWalletToken(input: $input) {
          card {
            id
            status
            digitalWalletTokens {
              id
              status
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
        mutation_string,
        variables: {
          input: {
            id: token.id,
            status: 'active'
          }
        },
        context: ctx
      )
    end

    it 'should return the expected response' do
      resp = response
      puts resp.inspect if resp.errors.present?

      c = resp.data.dig('updateDigitalWalletToken', 'card')
      expect(c).to match(
        'id' => card.id.to_s,
        'status' => 'active',
        'digitalWalletTokens' => [
          { 'id' => token.id.to_s, 'status' => 'active' }
        ]
      )
    end
  end
end
