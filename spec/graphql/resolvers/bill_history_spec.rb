require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::BillHistory do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:bill) { create :bill, creator: user, account: account }
  let(:ctx) { { current_user: user } }

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query billHistory($billId: ID!, $page: Int, $perPage: Int) {
          billHistory(billId: $billId, page: $page, perPage: $perPage) {
            page
            perPage
            items {
              id
              itemType
              name
              date
              amountInCents
              category
              ownership
            }
          }
        }
      GRAPHQL

    context 'account type' do
      let(:response) do
        query(query_string, variables: { bill_id: bill.id }, context: ctx)
      end

      it 'should return the expected response' do
        expect(response.data['billHistory']).to eq(
          'page' => 1,
          'perPage' => 3,
          'items' => []
        )
      end
    end
  end
end
