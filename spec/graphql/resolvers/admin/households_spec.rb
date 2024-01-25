require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::Households do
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
        expect(subject.resolve).to have_attributes(
          results: [],
          page_count: 1,
          total_count: 0
        )
      end
    end

    context 'with an authenticated user' do
      it 'returns all results' do
        expect(subject.resolve).to have_attributes(
          results: a_collection_containing_exactly(household),
          page_count: 1,
          total_count: 1
        )
      end
    end
  end

  describe '#integration' do
    let(:query_string) { <<-GRAPHQL }
        query adminHouseholds($ids: [ID!]) {
          adminHouseholds(ids: $ids) {
            results {
              ... on AdminHousehold {
                id
              }
            }
            pageCount
            totalCount
          }
        }
     GRAPHQL

    context 'household type' do
      let(:response) { query(query_string, variables: {}, context: context) }

      it 'returns all households' do
        puts response.inspect if response.errors.present?

        expect(response.data['adminHouseholds']).to eq(
          {
            'results' => [{ 'id' => household.id.to_s }],
            'pageCount' => 1,
            'totalCount' => 1
          }
        )
      end
    end
  end
end
