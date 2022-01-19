require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::UserReferrals do
  let!(:user) { create(:user) }
  let!(:referral) { create :referral_log, referrer: user }
  let!(:referral) { create :referral_log, referrer: user }
  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve
            .count
        ).to eq 0
      end
    end

    context 'with an authenticated user' do
      it 'returns active referrals a user has' do
        expect(subject.resolve.to_a).to eq [referral]
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query quotes {
          quotes {
            id
            title
            author
          } 
        }
      GRAPHQL

    context 'quote type' do
      let(:response) { query(query_string, variables: {}, context: context) }

      it 'should return the expected response' do
        expect(response.data['quotes'][0]).to eq(
          {
            id: quote.id.to_s,
            title: quote.title,
            author: quote.author
          }.stringify_keys
        )
      end
    end
  end
end
