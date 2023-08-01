require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::EditZetaTag do
  let(:user) { create(:user, :with_partner, :with_account) }
  let(:ctx) { { current_user: user } }
  let(:params) { { name: 'angry llama' } }

  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(**params)).to have_attributes(
          name: nil,
          errors: [{ path: %w[attributes user], message: 'must be signed in' }]
        )
      end
    end

    context 'with an authenticated user' do
      it 'returns the expected response if successful' do
        expect(subject.resolve(**params)).to have_attributes(
          name: 'angry-llama',
          errors: []
        )
      end

      context 'when the name is already taken' do
        before { create(:zeta_tag, name: 'angry-llama') }

        it 'returns the expected response' do
          expect(subject.resolve(**params)).to have_attributes(
            name: nil,
            errors: [
              {
                path: %w[attributes name],
                message: 'That tag is not available.'
              }
            ]
          )
        end
      end
    end
  end

  describe 'integration' do
    let(:gql_string) { <<-GRAPHQL }
      mutation editZetaTag($input: EditZetaTagInput!) {
        editZetaTag(input: $input) {
          name
          errors {
            path
            message
          }
        }
      }
    GRAPHQL

    let(:response) do
      mutation(gql_string, variables: { input: params }, context: ctx)
    end

    it 'should return the expected response' do
      puts response.errors unless response.errors.blank?
      expect(response.data['editZetaTag']).to match(
        'name' => 'angry-llama',
        'errors' => []
      )
    end
  end
end
