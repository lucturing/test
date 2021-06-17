require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::BillInfo do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end
  let(:bill_info) { account.bill_info }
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
      it 'returns bill info for the users last active relationship' do
        expect(subject.resolve).to eq bill_info
      end
    end
  end

  describe 'integration' do
    let(:query_string) do
      <<-GRAPHQL
        query billInfo {
          billInfo {
            id
            sharedSplitData {
              userId
              percentage
            }
            data {
              name
              amountInCents
            }
          }
        }
      GRAPHQL
    end

    context 'account type' do
      let(:response) { query(query_string, variables: {}, context: context) }

      it 'should return the expected response' do
        expect(response.data['billInfo']).to eq (
             {
               'id' => bill_info.id.to_s,
               'data' => [
                 { 'name' => 'Rent/Mortgage', 'amountInCents' => 0 },
                 { 'name' => 'Credit Card', 'amountInCents' => 0 },
                 { 'name' => 'Utilities', 'amountInCents' => 0 },
                 { 'name' => 'Everything Else', 'amountInCents' => 0 }
               ],
               'sharedSplitData' => [
                 { 'userId' => user.id.to_s, 'percentage' => 50 },
                 { 'userId' => partner.id.to_s, 'percentage' => 50 }
               ]
             }
           )
      end
    end
  end
end
