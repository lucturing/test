require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::EditHousehold do
  let(:user) { create(:user) }
  let(:household) { create(:household) }

  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'with an unauthenticated user' do
      let(:context) { { current_user: nil } }

      it 'returns an error response' do
        expect(
          subject.resolve(id: household.id, name: 'NeW hOuSeHoLd NaMe')
        ).to eq OpenStruct.new(
             household: nil,
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with an authenticated user' do
      let!(:role) do
        create(
          :household_user,
          user: user,
          household: household,
          role: 'manager'
        )
      end
      it 'returns an error if the household cant be found' do
        expect(subject.resolve(id: Household.maximum(:id) + 1)).to eq OpenStruct
             .new(
             household: nil,
             errors: [
               { path: %w[attributes id], message: 'could not be found' }
             ]
           )
      end
    end

    context 'with an authenticated but insufficiently permissioned user' do
      let!(:role) do
        create(
          :household_user,
          user: user,
          household: household,
          role: 'member'
        )
      end
      it 'returns an error' do
        expect(subject.resolve(id: household.id)).to eq OpenStruct.new(
             household: household,
             errors: [
               {
                 path: %w[attributes user],
                 message: 'cannot modify this household'
               }
             ]
           )
      end
    end

    describe 'integration' do
      let(:mutation_string) { <<-GRAPHQL }
          mutation editHousehold($input: EditHouseholdInput!) {
            editHousehold(input: $input) {
              household {
                id
                name
              }
              errors {
                message
                path
              }
            }
          }
          GRAPHQL

      let(:household) { create(:household) }
      let!(:role) do
        create(
          :household_user,
          user: user,
          household: household,
          role: 'manager'
        )
      end

      let(:response) do
        mutation(
          mutation_string,
          variables: {
            input: {
              id: household.id,
              name: 'Noodle House'
            }
          },
          context: {
            current_user: user
          }
        )
      end
      it 'should return the expected response' do
        puts response.inspect if response.errors.present?
        expect(response.data['editHousehold']).to eq(
          {
            'household' => {
              'id' => household.id.to_s,
              'name' => 'Noodle House'
            },
            'errors' => []
          }
        )
      end
    end
  end
end
