require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::BillsWithInfo, :include_vault_client do
  let(:account) do
    create(
      :account,
      :with_limits,
      bill_reserve_window_days: Date.current.end_of_month.day + 1
    )
  end
  let(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:rel) { Relationship.create_couple(user: user, partner: partner) }
  let(:bcp) { create :bill_counterparty, creator: user, account: account }

  let!(:bill) do
    create(
      :bill,
      creator: user,
      account: account,
      day_one: Date.tomorrow.mday,
      frequency: 'monthly',
      starts_on: Date.current,
      amount_in_cents: 12_345,
      name: 'Verizon',
      deprecated_bill_counterparty_id: bcp.id
    )
  end
  let!(:weekly_autopay_bill) do
    create(
      :bill,
      :autopay,
      creator: user,
      account: account,
      day_one: Date.tomorrow.wday,
      frequency: 'weekly',
      starts_on: Date.current,
      amount_in_cents: 345_67,
      name: 'Schmerizon'
    )
  end
  let(:context) { { current_user: user, app_version: app_version } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end
  let(:app_version) { '4.1.5' }

  before do
    allow(ENV).to receive(:fetch)
      .with('APP_VERSION_WITH_SKIP_SUPPORT', nil)
      .and_return('4.1.5')
    allow(ENV).to receive(:fetch)
      .with('BILL_HISTORY_MINIMUM_APP_VERSION', '4.3.2')
      .and_return('4.3.2')
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class.new(object: nil, context: {}, field: nil).resolve
        ).to eq Bill.none
      end
    end

    context 'with an authenticated user' do
      it 'doesnt return bills with payments outside the bill reserve range for upcoming' do
        bill.bill_payments.map do |billp|
          billp.update(due_date: billp.due_date + 32.days)
        end
        weekly_autopay_bill.bill_payments.map do |billp|
          billp.update(due_date: billp.due_date + 32.days)
        end

        expect(subject.resolve.to_a.map(&:id)).to eq %w[]
      end

      context 'users app supports skipped payments' do
        let(:app_version) { '4.1.5' }

        it 'returns bills with only skipped payments' do
          weekly_autopay_bill.bill_payments.map do |billp|
            billp.mark_skipped(skipped_by: user)
          end

          expect(subject.resolve.to_a.map(&:id)).to eq [
               bill.id,
               weekly_autopay_bill.id
             ]
        end
      end

      context 'supported app version unset' do
        let(:app_version) { '4.1.5' }

        before do
          allow(ENV).to receive(:fetch)
            .with('APP_VERSION_WITH_SKIP_SUPPORT', nil)
            .and_return(nil)
          allow(ENV).to receive(:fetch)
            .with('BILL_HISTORY_MINIMUM_APP_VERSION', '4.3.2')
            .and_return('4.3.2')
        end

        it 'does not return bills with only skipped payments' do
          weekly_autopay_bill.bill_payments.map do |billp|
            billp.mark_skipped(skipped_by: user)
          end

          expect(subject.resolve.to_a.map(&:id)).to eq [bill.id]
        end
      end

      context 'users app does not support skipped payments' do
        let(:app_version) { '4.1.4' }

        it 'does not return bills with only skipped payments' do
          weekly_autopay_bill.bill_payments.map do |billp|
            billp.mark_skipped(skipped_by: user)
          end

          expect(subject.resolve.to_a.map(&:id)).to eq [bill.id]
        end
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
            billPaymentsForReserveList {
              id
            }
          }
        }
      GRAPHQL

    context 'bills type' do
      let(:response) { query(query_string, variables: {}, context: context) }

      it 'should return the expected response' do
        expect(
          response.data['billsWithInfo'].map { |bwi|
            bwi.slice('id', 'name', 'amountInCents')
          }
        ).to match_array(
          [
            {
              'id' => bill.id.to_s,
              'name' => 'Verizon',
              'amountInCents' => 123_45
            },
            {
              'id' => weekly_autopay_bill.id.to_s,
              'name' => 'Schmerizon',
              'amountInCents' => 345_67
            }
          ]
        )
      end
    end
  end
end
