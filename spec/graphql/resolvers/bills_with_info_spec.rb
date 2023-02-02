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
  let(:bill_info) { account.bill_info }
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
  let(:new_bill_info_state) do
    [
      { 'name' => 'Rent/Mortgage', 'amountInCents' => 200_000 },
      { 'name' => 'bogus', 'amountInCents' => 0 }
    ]
  end
  let(:app_version) { '4.1.5' }

  before do
    bill_info.update(data: new_bill_info_state)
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
              trans: [],
              transfer: nil
            )
          )
        pseudo_bill =
          OpenStruct.new(
            Bill.new.attributes.symbolize_keys.merge(
              account: nil,
              amount_in_cents: 200_000,
              bill_counterparty: nil,
              counterparty: nil,
              bill_payments: [bp],
              creator: user,
              deleter: nil,
              frequency: 'monthly',
              id: obj_id,
              name: 'Rent/Mortgage',
              next_outstanding_bill_payment: bp,
              source: nil,
              schedule: nil,
              transfer: nil,
              upcoming_or_uncashed_bill_payments: [bp],
              bill_payments_for_reserve_list: BillPayment.none
            )
          )
        expect(subject.resolve.to_a).to(
          match_array [bill, weekly_autopay_bill, pseudo_bill]
        )
      end

      it 'doesnt return bills with payments outside the bill reserve range for upcoming' do
        bill.bill_payments.first.update(due_date: 31.days.from_now)
        weekly_autopay_bill.bill_payments.map do |billp|
          billp.update(due_date: billp.due_date + 31.days)
        end
        expect(subject.resolve.to_a.map(&:id)).to eq %w[bill-info-Rent/Mortgage]
      end

      context 'users app supports skipped payments' do
        let(:app_version) { '4.1.5' }

        it 'returns bills with only skipped payments' do
          weekly_autopay_bill.bill_payments.map do |billp|
            billp.mark_skipped(skipped_by: user)
          end

          expect(subject.resolve.to_a.map(&:id)).to eq [
               bill.id,
               weekly_autopay_bill.id,
               'bill-info-Rent/Mortgage'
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

          expect(subject.resolve.to_a.map(&:id)).to eq [
               bill.id,
               'bill-info-Rent/Mortgage'
             ]
        end
      end

      context 'users app does not support skipped payments' do
        let(:app_version) { '4.1.4' }

        it 'does not return bills with only skipped payments' do
          weekly_autopay_bill.bill_payments.map do |billp|
            billp.mark_skipped(skipped_by: user)
          end

          expect(subject.resolve.to_a.map(&:id)).to eq [
               bill.id,
               'bill-info-Rent/Mortgage'
             ]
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
            },
            {
              'id' => 'bill-info-Rent/Mortgage',
              'name' => 'Rent/Mortgage',
              'amountInCents' => 2000_00
            }
          ]
        )
      end
    end
  end
end
