require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::AutomationDisbursementSuggestions do
  let_it_be(:account) { create(:account) }
  let!(:bill) do
    create(
      :bill,
      account: account,
      creator: account.users.first,
      starts_on: Date.current,
      day_one: 1,
      day_two: 15,
      amount_in_cents: 100_00,
      frequency: 'weekly',
      reserve_mode: 'manual'
    )
  end

  let(:ctx) { { current_user: account.users.first } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  before { allow(SecureRandom).to receive(:hex).and_return('1234') }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { { current_user: nil } }
      it 'returns an empty response' do
        expect(
          subject.resolve(account_id: account.id, frequency: 'monthly')
        ).to eq []
      end
    end

    context 'with an authenticated user' do
      it 'returns the suggested disbursements' do
        expect(
          subject.resolve(account_id: account.id, frequency: 'monthly')
        ).to eq(
          [
            OpenStruct.new(
              to: bill.bill_reserve,
              amount_in_cents: 43_340,
              total_needed_in_cents: 43_340,
              other_contribution_amount_in_cents: 0,
              total_other_contribution_over_time: 0,
              paycheck_instance_count: 0.231,
              automation_instance_count: 0.231
            )
          ]
        )
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
      query paycheckDisbursementSuggestions($accountId: ID!, $frequency: String!) {
        paycheckDisbursementSuggestions(accountId: $accountId, frequency: $frequency) {
          id
          to {
            ... on BillReserve {
              id
            }
          }
          amountInCents
        }
      }
    GRAPHQL

    let(:response) do
      query(
        query_string,
        variables: {
          account_id: account.id,
          frequency: 'monthly'
        },
        context: ctx
      )
    end
    it 'should return the expected response' do
      puts response.errors unless response.errors.blank?

      expect(response.data['paycheckDisbursementSuggestions']).to eq (
           [
             {
               'id' => '1234',
               'to' => {
                 'id' => bill.bill_reserve.id.to_s
               },
               'amountInCents' => 43_340
             }
           ]
         )
    end
  end
end
