require 'rails_helper'

describe Mutations::JoinWaitlist do
  include GraphQL::TestHelpers

  let!(:waitlist) { Waitlist.create(name: 'personal_account') }
  let(:user) { create(:user) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(list: 'personal_account')).to eq OpenStruct.new(
             user: nil,
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with an authenticated user' do
      it 'returns an error if the waitlist cant be found' do
        expect(subject.resolve(list: 'crazy')).to eq OpenStruct.new(
             user: nil,
             errors: [{ path: %w[attributes list], message: 'does not exist' }]
           )
      end

      it 'creates the waitlist membership with the correct response if valid' do
        expect(subject.resolve(list: 'personal_account')).to eq OpenStruct.new(
             user: user.reload,
             errors: []
           )
      end

      it 'returns a successful response if the user is already enrolled' do
        user.user_waitlists.create(waitlist: waitlist)
        expect(subject.resolve(list: 'personal_account')).to eq OpenStruct.new(
             user: user.reload,
             errors: []
           )
      end
    end
  end

  describe 'integration' do
    let(:gql_string) { <<-GRAPHQL }
      mutation joinWaitlist($input: JoinWaitlistInput!) {
        joinWaitlist(input: $input) {
          user { id }
          errors {
            path
            message
          }
        }
      }
    GRAPHQL

    let(:response) do
      mutation(
        gql_string,
        variables: {
          input: {
            list: 'personal_account'
          }
        },
        context: ctx
      )
    end

    it 'should return the expected response' do
      expect(response.data['joinWaitlist']).to match(
        'user' => {
          'id' => user.id.to_s
        },
        'errors' => []
      )
    end
  end
end
