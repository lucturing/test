require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::OverviewComingUp do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:cp) { create(:counterparty, creator_id: user.id) }
  let(:goal) do
    create(:goal, account: account, user_ids: account.user_ids, creator: user)
  end
  let!(:xfer) do
    create(
      :transfer,
      from: cp,
      to: account,
      creator: user,
      amount_in_cents: 10_000,
      completion_estimate: 5.days.from_now
    ).reload
  end
  let!(:book_xfer) do
    create(
      :transfer,
      from: account,
      to: goal,
      creator: user,
      amount_in_cents: 5_000
    ).reload
  end

  let(:context) { { current_user: user } }
  let(:dd_tx) do
    create(
      :tran,
      account: account,
      amount_in_cents: 125_000,
      occurred_at: 20.days.ago,
      name: 'Direct Deposit'
    )
  end
  let(:dd_pi) do
    create(
      :prediction_item,
      account: account,
      amount_type: 'credit',
      amount_in_cents: 125_000,
      code: 'paycheck',
      source: dd_tx,
      confidence_score: 100
    )
  end

  let!(:dd_pt) { Predictive::TransDeriver.new(item: dd_pi).process }

  let(:dd_tx_30) do
    create(
      :tran,
      account: account,
      amount_in_cents: 125_000,
      occurred_at: 1.day.ago,
      name: 'Direct Deposit'
    )
  end
  let(:dd_pi_30) do
    create(
      :prediction_item,
      account: account,
      amount_type: 'credit',
      amount_in_cents: 125_000,
      code: 'paycheck',
      source: dd_tx_30,
      confidence_score: 100
    )
  end

  let!(:dd_pt_30) { Predictive::TransDeriver.new(item: dd_pi_30).process }

  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class.new(object: nil, context: {}, field: nil).resolve
        ).to eq OpenStruct.new(
             transfers: [],
             possible_transactions: [],
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with an authenticated user' do
      context 'with an account with a 14 day reserve window' do
        it 'returns all returns transfers the user can see' do
          account.update(bill_reserve_window_days: 14)
          response = subject.resolve
          expected =
            OpenStruct.new(
              transfers: [xfer, book_xfer],
              possible_transactions: [
                dd_pt,
                xfer.prediction_items.first.possible_trans.first,
                book_xfer.prediction_items.first.possible_trans.first
              ],
              errors: []
            )
          expect(response.transfers).to match_array expected.transfers
          expect(response.possible_transactions).to match_array expected
                        .possible_transactions
          expect(response.errors).to eq []
        end
      end

      context 'with an account with a 30 day reserve window' do
        it 'returns all returns transfers the user can see' do
          account.update(bill_reserve_window_days: 30)
          response = subject.resolve
          expected =
            OpenStruct.new(
              transfers: [xfer, book_xfer],
              possible_transactions: [
                dd_pt,
                dd_pt_30,
                xfer.prediction_items.first.possible_trans.first,
                book_xfer.prediction_items.first.possible_trans.first
              ],
              errors: []
            )
          expect(response.transfers).to match_array expected.transfers
          expect(response.possible_transactions).to match_array expected
                        .possible_transactions
          expect(response.errors).to eq []
        end
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query overviewComingUp($limit: Int) {
          overviewComingUp(limit: $limit) {
            id
            transfers {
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
            }
            possibleTransactions {
              id
              account {
                id
              }
              accountId
              amountInCents
              billPaymentId
              billPayment {
                id
              }
              categoryName
              category {
                id
              }
              checkDeposit {
                id
              }
              code
              comments {
                id
              }
              description
              displayDate
              goal {
                id
              }
              merchantHoldExpiresAt
              name
              notes {
                id
              }
              occurredAt
              originatedBills {
                id
              }
              originalCategory
              originalName
              ownership
              pending
              transfer {
                id
              }
              transferCompletionEstimate
              checkDepositCompletionEstimate
              sourceId
              sourceType
            }
          }
        }
      GRAPHQL

    let(:response) { query(query_string, variables: {}, context: context) }

    it 'should return the expected response' do
      expect(response.data['overviewComingUp']['transfers']).to match_array [
                    {
                      'id' => xfer.id.to_s,
                      'from' => {
                        'id' => xfer.from.id.to_s
                      },
                      'to' => {
                        'id' => xfer.to.id.to_s
                      },
                      'amountInCents' => xfer.amount_in_cents
                    },
                    {
                      'id' => book_xfer.id.to_s,
                      'from' => {
                        'id' => book_xfer.from.id.to_s
                      },
                      'to' => {
                        'id' => book_xfer.to.id.to_s
                      },
                      'amountInCents' => book_xfer.amount_in_cents
                    }
                  ]
      xfer_pt = xfer.prediction_items.first.possible_trans.first
      expected_one = {
        'id' => xfer_pt.id.to_s,
        'account' => {
          'id' => account.id.to_s
        },
        'accountId' => account.id.to_s,
        'amountInCents' => xfer_pt.amount_in_cents,
        'billPaymentId' => nil,
        'billPayment' => nil,
        'categoryName' => nil,
        'category' => nil,
        'checkDeposit' => nil,
        'code' => 'purchase',
        'comments' => [],
        'description' => xfer_pt.description,
        'displayDate' => xfer.completion_estimate.to_date.iso8601,
        'goal' => nil,
        'merchantHoldExpiresAt' => nil,
        'name' => xfer_pt.name,
        'notes' => [],
        'occurredAt' => xfer_pt.occurred_at.to_date.iso8601,
        'originatedBills' => [],
        'originalCategory' => nil,
        'originalName' => xfer_pt.name,
        'ownership' => 'shared',
        'pending' => true,
        'transfer' => {
          'id' => xfer.id.to_s
        },
        'transferCompletionEstimate' =>
          xfer.completion_estimate.to_date.iso8601,
        'checkDepositCompletionEstimate' =>
          xfer.completion_estimate.to_date.iso8601,
        'sourceId' => xfer.id.to_s,
        'sourceType' => 'Transfer'
      }
      expected_two = {
        'id' => dd_pt.id.to_s,
        'account' => {
          'id' => account.id.to_s
        },
        'accountId' => account.id.to_s,
        'amountInCents' => dd_pt.amount_in_cents,
        'billPaymentId' => nil,
        'billPayment' => nil,
        'categoryName' => nil,
        'category' => nil,
        'checkDeposit' => nil,
        'code' => 'purchase',
        'comments' => [],
        'description' => dd_pt.description,
        'displayDate' => dd_pt.occurred_at.to_date.iso8601,
        'goal' => nil,
        'merchantHoldExpiresAt' => nil,
        'name' => dd_pt.name,
        'notes' => [],
        'occurredAt' => dd_pt.occurred_at.to_date.iso8601,
        'originatedBills' => [],
        'originalCategory' => nil,
        'originalName' => dd_pt.name,
        'ownership' => 'shared',
        'pending' => true,
        'transfer' => nil,
        'transferCompletionEstimate' => dd_pt.occurred_at.to_date.iso8601,
        'checkDepositCompletionEstimate' => dd_pt.occurred_at.to_date.iso8601,
        'sourceId' => dd_tx.id.to_s,
        'sourceType' => 'DirectDeposit'
      }
      book_xfer_pt = book_xfer.prediction_items.first.possible_trans.first
      expected_three = {
        'id' => book_xfer_pt.id.to_s,
        'account' => {
          'id' => account.id.to_s
        },
        'accountId' => account.id.to_s,
        'amountInCents' => book_xfer_pt.amount_in_cents,
        'billPaymentId' => nil,
        'billPayment' => nil,
        'categoryName' => nil,
        'category' => nil,
        'checkDeposit' => nil,
        'code' => 'purchase',
        'comments' => [],
        'description' => book_xfer_pt.description,
        'displayDate' => book_xfer.completion_estimate.to_date.iso8601,
        'goal' => {
          'id' => book_xfer_pt.goal.id.to_s
        },
        'merchantHoldExpiresAt' => nil,
        'name' => book_xfer_pt.name,
        'notes' => [],
        'occurredAt' => book_xfer_pt.occurred_at.to_date.iso8601,
        'originatedBills' => [],
        'originalCategory' => nil,
        'originalName' => book_xfer_pt.name,
        'ownership' => 'shared',
        'pending' => true,
        'transfer' => {
          'id' => book_xfer.id.to_s
        },
        'transferCompletionEstimate' =>
          book_xfer.completion_estimate.to_date.iso8601,
        'checkDepositCompletionEstimate' =>
          book_xfer.completion_estimate.to_date.iso8601,
        'sourceId' => book_xfer.id.to_s,
        'sourceType' => 'Transfer'
      }
      possible = response.data['overviewComingUp']['possibleTransactions']
      expect(possible).to match_array [
                    expected_one,
                    expected_two,
                    expected_three
                  ]
    end
  end
end
