require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::AsyncClientEvents do
  let(:user) { create(:user) }
  let!(:ace) { create(:async_client_event, user: user) }
  let(:subject) do
    described_class.new(
      object: nil,
      context: {
        current_user: user
      },
      field: nil
    )
  end

  describe '#resolve' do
    it 'returns nothing if theres no user' do
      expect(
        described_class.new(object: nil, context: {}, field: nil).resolve
      ).to eq []
    end
    it 'returns an array of events when they exist' do
      expect(subject.resolve).to eq [ace]
    end

    it 'doesnt return processed events' do
      ace.update(processed_at: Time.current)
      expect(subject.resolve).to eq []
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query asyncClientEvents {
          asyncClientEvents {
            id
          }
        }
      GRAPHQL

    let(:response) do
      query(query_string, variables: {}, context: { current_user: user })
    end

    it 'should return the expected response' do
      r = response.data['asyncClientEvents'].first
      expect(r['id']).to eq ace.id.to_s
    end
  end
end
