require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::BillsWithInfo do
  let(:account) { create(:account, bill_reserve_window_days: 30) }
  let(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:rel) { Relationship.create_couple(user: user, partner: partner) }
  let(:bill_info) { account.bill_info }
  let(:bcp) { create :bill_counterparty, creator: user, account: account }
  let!(:bill) do
    create(
      :bill,
      creator: user,
      account: account,
      day_one: 1,
      frequency: 'monthly',
      starts_on: Date.current,
      amount_in_cents: 12_345,
      name: 'Verizon',
      deprecated_bill_counterparty_id: bcp.id
    )
  end
  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end
  let(:new_bill_info_state) do
    [
      { 'name' => 'Rent/Mortgage', 'amountInCents' => 200_000 },
      { 'name' => 'bogus', 'amountInCents' => 0 }
    ]
  end

  before { bill_info.update(data: new_bill_info_state) }

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class.new(object: nil, context: {}, field: nil).resolve
        ).to eq Bill.none
      end
    end

    context 'with an authenticated user' do
      it 'returns bill info for the users last active relationship excluding bills for 0 value' do
        obj_id = 'bill-info-Rent/Mortgage'
        bp =
          OpenStruct.new(
            BillPayment.new.attributes.symbolize_keys.merge(
              id: "#{obj_id}-pmt",
              amount_in_cents: 200_000,
              account: nil,
              bill: nil,
              bill_counterparty: nil,
              creator: nil,
              canceler: nil,
              editable?: false,
              trans: []
            )
          )
        expect(subject.resolve.to_a).to match_array [
                      bill,
                      OpenStruct.new(
                        Bill.new.attributes.symbolize_keys.merge(
                          account: nil,
                          amount_in_cents: 200_000,
                          bill_counterparty: nil,
                          counterparty: nil,
                          transfer: nil,
                          bill_payments: [bp],
                          creator: user,
                          deleter: nil,
                          frequency: 'monthly',
                          id: obj_id,
                          name: 'Rent/Mortgage',
                          next_bill_payment: bp,
                          source: nil,
                          upcoming_or_uncashed_bill_payments: [bp]
                        )
                      )
                    ]
      end

      it 'doesnt return bills with payments outside the bill reserve range for upcoming' do
        bill.bill_payments.first.update(due_date: 31.days.from_now)
        expect(subject.resolve.to_a.map(&:id)).to eq %w[bill-info-Rent/Mortgage]
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query billsWithInfo {
          billsWithInfo {
            account {
              id
            }
            amountBasis
            amountInCents
            billCounterparty {
              id
            }
            billPayments {
              id
            }
            creator {
              id
            }
            deleter {
              id
            }
            deletedAt
            dayOne
            dayTwo
            frequency
            id
            monthOne
            monthTwo
            name
            nextBillPayment {
              id
              amountInCents
              memo
              processedAt
              sendDate
              tpStatus
              account {
                id
              }
              bill {
                id
              }
              billId
              billCounterparty {
                id
              }
              zetaContext
              creator {
                id
              }
              canceler {
                id
              }
              canceledAt
              dueDate
              deliverByDate
              editable
              transaction {
                id
              }
            }
            billCounterparty {
              id
            }
            notes
            sourceId
            sourceType
            source {
              ... on Transaction {
                id
              }
              ... on ExternalAccount {
                id
              }
            }
            splitData {
              userId
              percentage
            }
            startsOn
            upcomingOrUncashedBillPayments {
              id
            }
          }
        }
      GRAPHQL

    context 'bills type' do
      let(:response) { query(query_string, variables: {}, context: context) }

      it 'should return the expected response' do
        expect(response.data['billsWithInfo'][0]['id']).to eq bill.id.to_s
        expect(response.data['billsWithInfo'][0]['name']).to eq 'Verizon'
        expect(response.data['billsWithInfo'][0]['amountInCents']).to eq 12_345
        expect(
          response.data['billsWithInfo'][0]['billCounterparty']['id']
        ).to eq bcp.id.to_s
        expect(
          response.data['billsWithInfo'][1]['id']
        ).to eq 'bill-info-Rent/Mortgage'
        expect(response.data['billsWithInfo'][1]['name']).to eq 'Rent/Mortgage'
        expect(response.data['billsWithInfo'][1]['amountInCents']).to eq 200_000
      end
    end
  end
end
