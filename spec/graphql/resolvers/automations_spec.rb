require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Automations do
  let(:user) { create :user }
  let!(:account) { create :account, owners: [user] }
  let!(:paycheck) { create :paycheck, account: account }

  let(:ctx) { { current_user: user } }

  subject { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    it 'returns expected result' do
      result = subject.resolve(account_ids: [account.id])
      expect(result.paychecks).to eq [paycheck]
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
      query automations($accountIds: [ID!]!) {
        automations(accountIds: $accountIds) {
          paychecks {
            id
          }
          smartBills {
            id
          }
          errors {
            message
          }
        }
      }
    GRAPHQL

    let(:response) do
      query(query_string, variables: { accountIds: [account.id] }, context: ctx)
    end
    it 'should return the expected response' do
      puts response.errors unless response.errors.blank?
      expect(response.data['automations']['paychecks']).to(
        eq([{ 'id' => paycheck.id.to_s }])
      )
    end
  end
end
