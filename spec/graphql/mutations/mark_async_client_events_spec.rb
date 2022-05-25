require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::MarkAsyncClientEvents do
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
        described_class
          .new(object: nil, context: {}, field: nil)
          .resolve(ids: [ace.id])
      ).to eq OpenStruct.new(
           ok: false,
           errors: [{ path: %w[attributes user], message: 'must be signed in' }]
         )
    end
    it 'returns ok and updates the event' do
      expect(subject.resolve(ids: [ace.id])).to eq OpenStruct.new(
           ok: true,
           errors: []
         )
      expect(ace.reload.processed_at).to_not eq nil
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation markAsyncClientEvents($input: MarkAsyncClientEventsInput!) {
          markAsyncClientEvents(input: $input) {
            ok
          }
        }
      GRAPHQL

    let(:response) do
      query(
        query_string,
        variables: {
          input: {
            ids: [ace.id]
          }
        },
        context: {
          current_user: user
        }
      )
    end

    it 'should return the expected response' do
      puts response.inspect
      r = response.data['markAsyncClientEvents']
      expect(r['ok']).to eq true
    end
  end
end
