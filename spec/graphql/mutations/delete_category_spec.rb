require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::DeleteCategory do
  let(:account) { create :account }
  let(:user) { account.users.first }
  let(:partner) { user.onboarding_partner }
  let(:custom) { create(:category, team: account.team, custom: true) }
  let(:other_custom) { create(:category, custom: true) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(id: custom.id)).to eq OpenStruct.new(
             ok: false,
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with an authenticated user' do
      it 'expects the provided id to be for the user' do
        expect(subject.resolve(id: other_custom.id)).to eq OpenStruct.new(
             ok: false,
             errors: [
               { path: %w[attributes id], message: 'could not be found' }
             ]
           )
      end

      it 'wont delete a system category' do
        expect(
          subject.resolve(id: Category.for_user(user).not_custom.first.id)
        ).to eq OpenStruct.new(
             ok: false,
             errors: [{ path: %w[attributes id], message: "can't be removed" }]
           )
      end

      it 'successfully issues a call to the destroyer and returns the expected response' do
        dest = Categories::Destroyer.new(category: custom)
        expect(dest).to receive(:process).and_call_original
        expect(Categories::Destroyer).to receive(:new).with(
          category: custom
        ).and_return dest

        expect(subject.resolve(id: custom)).to eq OpenStruct.new(
             ok: true,
             errors: []
           )
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation deleteCategory($input: DeleteCategoryInput!) {
        deleteCategory(input: $input) {
          ok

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
            id: custom.id.to_s
          }
        },
        context: ctx
      )
    end

    it 'should return the expected response' do
      resp = response.data.dig('deleteCategory')
      expect(resp['ok']).to eq true
      expect(resp['errors']).to eq []
    end
  end
end
