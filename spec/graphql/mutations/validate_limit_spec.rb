require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::ValidateLimit do
  let(:account) { create(:account) }
  let(:user) { account.users.first }

  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, field: nil, context: context)
  end
  let(:resolve) do
    subject.resolve(
      from_id: account.id,
      from_type: 'Account',
      limit_type: 'ach_credit',
      amount_in_cents: 10_000
    )
  end

  describe '#resolve' do
    context 'without a logged in user' do
      let(:context) { { current_user: nil } }

      it 'returns an error' do
        expect(resolve).to eq OpenStruct.new(
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with a logged in user' do
      it 'returns an error if the source isnt supported' do
        expect(
          subject.resolve(
            from_id: user.id,
            from_type: 'User',
            limit_type: 'ach_credit',
            amount_in_cents: 10_000
          )
        ).to eq OpenStruct.new(
             errors: [
               {
                 path: %w[attributes fromId],
                 message:
                   'Sorry, there was a problem checking your limit from that account. Please contact your concierge if the problem persists.'
               }
             ]
           )
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation validateLimit($input: ValidateLimitInput!) {
        validateLimit(input: $input) {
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
            from_id: account.id,
            from_type: 'Account',
            limit_type: 'wire',
            amount_in_cents: 10_000
          }
        },
        context: context
      )
    end

    it 'should return the expected response' do
      # result = response.data.dig('validateLimit', 'errors')[0]
      # expect(result['path']).to eq []
      # expect(result['message']).to eq []
    end
  end
end
