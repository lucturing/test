require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::ContentBlocks do
  let!(:user) { create(:user, :with_partner, :with_account) }
  let!(:block) { create(:content_block) }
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
            .resolve(keys: [block.key])
        ).to eq ContentBlock.none
      end
    end

    context 'with an authenticated user' do
      it 'returns accounts a user has' do
        expect(subject.resolve(keys: [block.key]).to_a).to eq [block]
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query contentBlocks($keys: [String!]!) {
          contentBlocks(keys: $keys) {
            id
            content
            contentType
            key
          }
        }
      GRAPHQL

    context 'contentBlock type' do
      let(:response) do
        query(query_string, variables: { keys: [block.key] }, context: context)
      end

      it 'should return the expected response' do
        puts response.inspect
        o = OpenStruct.new(response.data['contentBlocks'][0])
        expect(o.id).to eq block.id.to_s
        expect(o.content).to eq block.content
        expect(o.contentType).to eq block.content_type
        expect(o.key).to eq block.key
      end
    end
  end
end
