require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::AuthorizeAstra, :include_vault_client do
  let!(:user) { create :user, :with_profile }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'user is not signed in' do
      let(:ctx) { { current_user: nil } }

      it 'returns an empty response' do
        expect(subject.resolve).to eq OpenStruct.new(
             access_token: nil,
             errors: [
               { path: %w[attributes user], message: 'User must be signed in' }
             ]
           )
      end
    end

    context 'with a logged in user' do
      it 'returns an access token', :aggregate_failures do
        resp = subject.resolve
        expect(resp.access_token).to be_present
        expect(resp.errors).to be_empty
      end

      context 'authorization fails' do
        before do
          allow(vault_client.astra_identity_api).to receive(:get_token)
            .and_return(
            build :api_response,
                  status: 403,
                  data: {
                    'code': 403,
                    'name': 'Forbidden',
                    'description':
                      'Client ABC_123 is not configured for partner identity verification.'
                  }
          )
        end

        it 'returns formatted errors' do
          expect(subject.resolve).to eq OpenStruct.new(
               access_token: nil,
               errors: [
                 {
                   path: %w[attributes message],
                   message:
                     'An error occurred related to loading debit card transfers. Please try again later.'
                 }
               ]
             )
        end
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation authorizeAstra($input: AuthorizeAstraInput!) {
        authorizeAstra(input: $input) {
          accessToken
          errors {
            path
            message
          }
        }
      }
      GRAPHQL

    let(:response) do
      mutation(mutation_string, variables: { input: {} }, context: ctx)
    end

    it 'should return the expected response' do
      puts response.inspect if response.errors.present?

      expect(response.data).to match(
        'authorizeAstra' => {
          'accessToken' => user.reload.astra_access_token,
          'errors' => []
        }
      )
    end
  end
end
