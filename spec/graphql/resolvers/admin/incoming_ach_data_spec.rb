require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::IncomingAchData do
  let(:admin) { create(:admin) }
  let!(:account) { create :account }
  let!(:paycheck_stream) do
    create :paycheck_stream,
           :with_incoming_ach_datum,
           account:
  end

  let(:ctx) { { current_admin: admin } }

  subject { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    it 'returns expected result' do
      expect(subject.resolve(account_id: [account.id]).incoming_ach_data).to eq paycheck_stream.incoming_ach_data
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
      query adminIncomingAchData($accountId: ID!) {
        adminIncomingAchData(accountId: $accountId) {
          incomingAchData {
            id
            status
          }
          pageCount
        }
      }
    GRAPHQL

    let(:response) do
      query(query_string, variables: { accountId: account.id }, context: ctx)
    end
    it 'should return the expected response' do
      puts response.errors unless response.errors.blank?

      expect(response.data['adminIncomingAchData']).to(
        eq(
          {
            'pageCount' => 1,
            'incomingAchData' => [
              {
                'id' => paycheck_stream.incoming_ach_data.first.id.to_s,
                'status' => paycheck_stream.incoming_ach_data.first.status
              }
            ]
          }
        )
      )
    end
  end
end
