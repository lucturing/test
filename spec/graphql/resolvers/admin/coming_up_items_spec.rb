require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::ComingUpItems do
  # Choosing a date that is not the first or last of the month/near a weekend/holiday/etc. to avoid schedule flapping
  before { Timecop.freeze(Date.parse('2023-08-28')) }
  after { Timecop.return }

  let(:admin) { create(:admin) }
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
  let(:automation) do
    create(
      :automation,
      starts_on: Date.current,
      frequency: 'monthly',
      day_one: 3.days.from_now.day,
      account: account,
      creator: user
    )
  end
  let!(:automation_rule) do
    create(:automation_rule, automation: automation).tap do |ar|
      ar.automation_disbursements.create(target: goal, amount_in_cents: 50_00)
    end
  end
  let!(:automation_instance) { automation_rule.automation_instances.last }

  let(:context) { { current_admin: admin } }

  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve(account_id: account.id)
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
          response = subject.resolve(account_id: account.id, user_id: user.id)
          expected =
            OpenStruct.new(
              transfers: [],
              possible_transactions: [
                xfer.prediction_items.first.possible_trans.first,
                book_xfer.prediction_items.first.possible_trans.first,
                automation_instance.possible_trans.first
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
          response = subject.resolve(account_id: account.id)
          expected =
            OpenStruct.new(
              transfers: [],
              possible_transactions: [
                xfer.prediction_items.first.possible_trans.first,
                book_xfer.prediction_items.first.possible_trans.first,
                automation_instance.possible_trans.first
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
    let(:full_set_query_string) { <<-GRAPHQL }
        query adminComingUp($accountId: ID!) {
          adminComingUp(accountId: $accountId) {
            id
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

    let(:simple_query_string) { <<-GRAPHQL }
      query adminComingUp($accountId: ID!) {
        adminComingUp(accountId: $accountId) {
            id
            possibleTransactions {
              id
              recurringTransferFrequency
            }
          }
        }
      GRAPHQL

    let(:response) do
      query(
        simple_query_string,
        variables: {
          account_id: account.id
        },
        context: context
      )
    end

    it 'should return the expected response' do
      puts response.errors unless response.errors.blank?
      xfer_pt = xfer.prediction_items.first.possible_trans.first
      expected_one = {
        'id' => xfer_pt.id.to_s,
        'recurringTransferFrequency' => nil
      }

      book_xfer_pt = book_xfer.prediction_items.first.possible_trans.first
      expected_three = {
        'id' => book_xfer_pt.id.to_s,
        'recurringTransferFrequency' => nil
      }
      expected_four = {
        'id' => automation_instance.possible_trans.first.id.to_s,
        'recurringTransferFrequency' => automation.frequency
      }
      expected = [expected_one, expected_three, expected_four]
      possible = response.data['adminComingUp']['possibleTransactions']

      expect(possible).to match_array expected
    end
  end
end
