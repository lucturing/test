require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::UpdateUserFtes do
  let(:admin) { create(:admin) }
  let!(:user) { create(:user) }
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(
                 user_id: user.id,
                 seen_ftes: ['Test']
               )).to eq OpenStruct.new(
                 user: nil,
                 errors: [
                   {
                     path: %w[attributes admin],
                     message: 'must be signed in'
                   }
                 ]
               )
      end
    end

    context 'with an authenticated admin' do
      it 'returns an error if the team cant be found' do
        expect(subject.resolve(
                 user_id: 123,
                 seen_ftes: ['Test']
               )).to eq OpenStruct.new(
                 user: nil,
                 errors: [
                   {
                     path: %w[attributes user],
                     message: 'could not be found'
                   }
                 ]
               )
      end

      it 'updates user ftes' do
        expect do
          subject.resolve(user_id: user.id, seen_ftes: ['Test'])
        end.to change { user.reload.seen_ftes }.from([]).to(['Test'])
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation adminUpdateUserFtes($input: AdminUpdateUserFtesInput!) {
        adminUpdateUserFtes(input: $input) {
          user {
            seenFtes
          }
          errors {
            path
            message
          }
        }
      }
    GRAPHQL

    let(:response) do
      mutation(mutation_string,
               variables: { input: {
                 user_id: user.id,
                 seen_ftes: ['lol']
               } },
               context: ctx)
    end

    it 'should return the expected response' do
      puts response.inspect if response.errors.present?

      expect(response.data).to match(
        'adminUpdateUserFtes' => {
          'user' => {
            'seenFtes' => ['lol']
          },
          'errors' => []
        }
      )
    end
  end
end
