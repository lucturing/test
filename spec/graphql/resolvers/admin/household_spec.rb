require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::Household do
  let!(:household) { create(:household) }
  let(:admin) { create(:admin) }

  let(:context) { { current_admin: admin } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:context) { { current_admin: nil } }

      it 'returns an empty response' do
        expect(subject.resolve(id: household.id)).to eq nil
      end
    end

    context 'with an authenticated user' do
      it 'returns all results' do
        expect(subject.resolve(id: household.id)).to eq household
      end
    end
  end

  describe '#integration' do
    let(:query_string) { <<-GRAPHQL }
        query adminHousehold($id: ID!) {
          adminHousehold(id: $id) {
            id
          }
        }
     GRAPHQL

    context 'household type' do
      let(:response) do
        query(query_string, variables: { id: household.id }, context: context)
      end

      it 'returns a household' do
        expect(response.data['adminHousehold']).to eq(
          { 'id' => household.id.to_s }
        )
      end
    end
  end
end
