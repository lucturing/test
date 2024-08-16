require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::PaycheckStreams do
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
      expect(subject.resolve(account_id: [account.id])).to eq [paycheck_stream]
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
      query adminPaycheckStreams($accountId: ID!) {
        adminPaycheckStreams(accountId: $accountId) {
          id
          name
          companyDesc
          automatable
          incomingAchData {
            id
            status
          }
          possibleTrans {
            id
            name
          }
        }
      }
    GRAPHQL

    let(:response) do
      query(query_string, variables: { accountId: account.id }, context: ctx)
    end
    it 'should return the expected response' do
      puts response.errors unless response.errors.blank?

      expect(response.data['adminPaycheckStreams']).to(
        eq(
          [
            {
              'id' => paycheck_stream.id.to_s,
              'name' => paycheck_stream.name,
              'companyDesc' => paycheck_stream.company_desc,
              'automatable' => paycheck_stream.automatable?,
              'incomingAchData' => [
                {
                  'id' => paycheck_stream.incoming_ach_data.first.id.to_s,
                  'status' => paycheck_stream.incoming_ach_data.first.status
                }
              ],
              'possibleTrans' => []
            }
          ]
        )
      )
    end
  end
end
