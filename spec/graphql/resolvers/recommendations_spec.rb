require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Recommendations do
  let!(:user) { create(:user) }
  let(:context) { { current_user: user } }

  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class.new(object: nil, context: {}, field: nil).resolve
        ).to eq nil
      end
    end

    context 'with an authenticated user' do
      it 'returns all the features' do
        expect(subject.resolve).to eq ::Recommendation.all
      end
    end
  end

  describe 'integration' do
    let(:query_type) { 'currentUser' }
    let(:query_string) { <<-GRAPHQL }
        query recommendations {
          recommendations {
            id
            title
            body
            ctaLocation
            imgUrl
            backgroundColor
            position
          }
        }
      GRAPHQL

    context 'recommendation type' do
      let(:response) { query(query_string, variables: {}, context: context) }

      it 'should return the expected response' do
        expect(response.data.dig('recommendations').first).to include(
          {
            'title' => 'Get paid 2 days early!',
            'body' => 'Tap here to add Direct Deposit to Zeta.',
            'ctaLocation' => 'direct_deposit',
            'imgUrl' => 'some_cloudfront_link_i_am_a_placeholder_string',
            'backgroundColor' => '#B0E6F2',
            'position' => 1
          }
        )
      end
    end
  end
end
