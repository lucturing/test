require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::PaySomeone do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:cp) { create(:counterparty, creator_id: user.id) }
  let!(:xfer) do
    create(
      :transfer,
      from: cp,
      to: account,
      creator: user,
      amount_in_cents: 10_000,
      completion_estimate: 5.days.from_now,
      context: PaySomeone::Query::CONTEXT
    ).reload
  end

  let(:subject) do
    described_class.new(
      object: nil, context: { current_user: user }, field: nil
    )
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
      it 'returns the upcoming results of the pay someone query' do
        q = PaySomeone::Query.new(user: user, filter: 'upcoming')
        expect(q).to receive(:results).and_return [xfer]
        expect(PaySomeone::Query).to receive(:new).with(
          user: user, filter: 'upcoming'
        ).and_return q
        expect(subject.resolve).to match_array [xfer]
      end

      it 'returns the historical results of the pay someone query' do
        q = PaySomeone::Query.new(user: user, filter: 'historical')
        expect(q).to receive(:results).and_return [xfer]
        expect(PaySomeone::Query).to receive(:new).with(
          user: user, filter: 'historical'
        ).and_return q
        expect(subject.resolve(filter: 'historical')).to match_array [xfer]
      end
    end
  end

  describe 'integration' do
    let(:query_string) do
      <<-GRAPHQL
        query paySomeone($filter: String) {
          paySomeone(filter: $filter) {
            ... on Transfer {
              id
              from {
                ... on Account {
                  id
                }
                ... on Counterparty {
                  id
                }
                ... on Subaccount {
                  id
                }
              }
              to {
                ... on Account {
                  id
                }
                ... on Counterparty {
                  id
                }
                ... on Subaccount {
                  id
                }
              }
              amountInCents
              objectType
            }
            ... on BillPayment {
              id
              objectType
            }
          }
        }
      GRAPHQL
    end

    let(:response) do
      query(query_string, variables: {}, context: { current_user: user })
    end

    it 'should return the expected response' do
      expect(response.data['paySomeone']).to match_array [
                    {
                      'id' => xfer.id.to_s,
                      'from' => { 'id' => xfer.from.id.to_s },
                      'to' => { 'id' => xfer.to.id.to_s },
                      'amountInCents' => xfer.amount_in_cents,
                      'objectType' => 'Transfer'
                    }
                  ]
    end
  end
end
