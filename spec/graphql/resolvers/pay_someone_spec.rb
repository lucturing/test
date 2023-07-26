require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::PaySomeone do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:other_account) { create(:account, owners: [user]) }
  let(:individual_account) do
    create(:account, :individual, owners: [account.users.last])
  end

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

  let!(:zpay_xfer) do
    create(
      :transfer,
      from: account,
      to: individual_account,
      creator: user,
      amount_in_cents: 10_00,
      completion_estimate: 5.days.from_now,
      context: PaySomeone::Query::ZETA_PAY_CONTEXT
    ).reload
  end

  let!(:other_xfer) do
    create(
      :transfer,
      from: cp,
      to: other_account,
      creator: user,
      amount_in_cents: 10_000,
      completion_estimate: 5.days.from_now,
      context: PaySomeone::Query::CONTEXT
    ).reload
  end

  let(:ctx) { { current_user: user } }

  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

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
          user: user,
          account: user.main_account,
          filter: 'upcoming',
          include_zeta_pay: false
        ).and_return q
        expect(subject.resolve).to match_array [xfer]
      end

      it 'returns the historical results of the pay someone query' do
        q = PaySomeone::Query.new(user: user, filter: 'historical')
        expect(q).to receive(:results).and_return [xfer]
        expect(PaySomeone::Query).to receive(:new).with(
          user: user,
          account: user.main_account,
          filter: 'historical',
          include_zeta_pay: false
        ).and_return q
        expect(subject.resolve(filter: 'historical')).to match_array [xfer]
      end

      it 'returns the filtered results of the pay someone query when account ID is provided' do
        q =
          PaySomeone::Query.new(
            user: user,
            account: other_account,
            filter: 'upcoming'
          )
        expect(q).to receive(:results).and_return [other_xfer]
        expect(PaySomeone::Query).to receive(:new).with(
          user: user,
          account: other_account,
          filter: 'upcoming',
          include_zeta_pay: false
        ).and_return q
        expect(subject.resolve(account_id: other_account.id)).to(
          match_array [other_xfer]
        )
      end

      context 'with zeta pay' do
        let(:ctx) { { current_user: user, app_version: '6.1.0' } }

        it 'returns the upcoming results of the pay someone query' do
          expect(subject.resolve).to match_array [xfer, zpay_xfer]
        end
      end
    end
  end

  describe 'integration' do
    let(:ctx) { { current_user: user, app_version: '6.1.0' } }

    let(:query_string) { <<-GRAPHQL }
        query paySomeone($filter: String) {
          paySomeone(filter: $filter) {
            ... on Transfer {
              zetaContext
              id
              from {
                ... on Account {
                  id
                }
                ... on Counterparty {
                  id
                }
                ... on Goal {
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
                ... on Goal {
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

    let(:response) do
      query(query_string, variables: {}, context: { current_user: user })
    end

    it 'should return the expected response' do
      expect(response.data['paySomeone']).to match_array(
        [
          {
            'id' => xfer.id.to_s,
            'zetaContext' => 'paysomeone',
            'from' => {
              'id' => xfer.from.id.to_s
            },
            'to' => {
              'id' => xfer.to.id.to_s
            },
            'amountInCents' => xfer.amount_in_cents,
            'objectType' => 'Transfer'
          }
        ]
      )
    end
  end
end
