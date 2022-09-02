require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::PaginatedBills do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let!(:bill) do
    create(
      :bill,
      creator: user,
      account: account,
      day_one: 1,
      frequency: 'monthly',
      starts_on: Date.current
    )
  end

  let!(:flex_bill) do
    create(
      :bill,
      reserve_mode: :manual,
      creator: user,
      account: account,
      day_one: 1,
      frequency: 'monthly',
      starts_on: Date.current
    )
  end
  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class.new(object: nil, context: {}, field: nil).resolve
        ).to be nil
      end
    end

    context 'with an authenticated user' do
      it 'returns bill info for the users last active relationship' do
        expect(subject.resolve.bills.to_a).to eq [bill]
      end
    end

    context 'when filtering by reserve mode' do
      it 'defaults to smart reserve bills' do
        expect(subject.resolve.bills.to_a).to eq [bill]
      end

      context 'with paid smart bills' do
        let!(:bill) do
          create(
            :bill,
            :skip_payment_creation,
            creator: user,
            account: account,
            day_one: 1,
            frequency: 'monthly',
            starts_on: Date.current
          )
        end
        let!(:smart_bill_2) do
          create :bill,
                 :skip_payment_creation,
                 reserve_mode: :smart,
                 creator: user,
                 account: account,
                 day_one: 1,
                 frequency: 'monthly',
                 starts_on: Date.current
        end

        let!(:paid_bp) { create :bill_payment, :paid, bill: smart_bill_2 }
        let!(:unpaid_bp) do
          create :bill_payment, due_date: 2.days.ago, bill: bill
        end

        it 'returns all smart bills regardless' do
          expect(
            subject.resolve(reserve_mode: 'smart').bills.to_a.map(&:id)
          ).to eq [bill, smart_bill_2].map(&:id)
        end
      end

      it 'can return flex bills too' do
        expect(subject.resolve(reserve_mode: 'manual').bills.to_a).to eq [
             flex_bill
           ]
      end

      context 'with paid flex bills' do
        let!(:flex_bill) do
          create(
            :bill,
            :skip_payment_creation,
            reserve_mode: :manual,
            creator: user,
            account: account,
            day_one: 1,
            frequency: 'monthly',
            starts_on: Date.current
          )
        end
        let!(:flex_bill_2) do
          create :bill,
                 :skip_payment_creation,
                 reserve_mode: :manual,
                 creator: user,
                 account: account,
                 day_one: 1,
                 frequency: 'monthly',
                 starts_on: Date.current
        end

        let!(:ancient_paid_bp) do
          create :bill_payment, :paid, due_date: 6.months.ago, bill: flex_bill_2
        end

        let!(:paid_bp) { create :bill_payment, :paid, bill: flex_bill_2 }
        let!(:other_bp) do
          create :bill_payment, due_date: 2.days.from_now, bill: flex_bill
        end

        it 'returns all flex bills regardless' do
          expect(
            subject.resolve(reserve_mode: 'manual').bills.to_a.map(&:id)
          ).to eq [flex_bill, flex_bill_2].map(&:id)
        end
      end

      context 'with multiple pages of bills' do
        let!(:bill) do
          create(
            :bill,
            :skip_payment_creation,
            name: 'bill',
            creator: user,
            account: account,
            day_one: 1,
            frequency: 'monthly',
            starts_on: Date.current
          )
        end

        let!(:another_bill) do
          create(
            :bill,
            :skip_payment_creation,
            name: 'another bill',
            creator: user,
            account: account,
            day_one: 1,
            frequency: 'monthly',
            starts_on: Date.current
          )
        end
        let!(:other_bill) do
          create(
            :bill,
            :skip_payment_creation,
            name: 'other bill',
            creator: user,
            account: account,
            day_one: 1,
            frequency: 'monthly',
            starts_on: Date.current
          )
        end
        let!(:bp1) do
          Timecop.freeze(1.day.ago) do
            create :bill_payment, bill: bill, due_date: 5.days.from_now
          end
        end
        let!(:bp1a) do
          Timecop.freeze(1.day.ago) do
            create :bill_payment, bill: bill, due_date: 2.days.from_now
          end
        end

        let!(:bp2) do
          Timecop.freeze(1.day.ago) do
            create :bill_payment, bill: another_bill, due_date: 1.day.from_now
          end
        end

        let!(:bp3) do
          Timecop.freeze(1.day.ago) do
            create :bill_payment, bill: other_bill, due_date: 3.days.from_now
          end
        end

        it 'orders by next due date' do
          expect(
            subject.resolve(page: 1, per_page: 2).bills.to_a.map(&:name)
          ).to eq [another_bill.name, bill.name]

          expect(
            subject.resolve(page: 2, per_page: 2).bills.to_a.map(&:name)
          ).to eq [other_bill.name]
        end
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query paginatedBills($page: Int, $perPage: Int, $accountIds: [ID!], $reserveMode: String) {
          paginatedBills(page: $page, perPage: $perPage, accountIds: $accountIds,reserveMode: $reserveMode) {
            page
            perPage
            total
            bills {
              id
              emoji
              nextUnpaidDueDate
              reserveTargetInCents
            }
          }
        }
      GRAPHQL

    context 'bills type' do
      let(:response) do
        query(
          query_string,
          variables: {
            account_ids: [account.id]
          },
          context: context
        )
      end

      it 'should return the expected response' do
        expect(response.data['paginatedBills']).to match(
          'page' => 1,
          'perPage' => 20,
          'total' => 1,
          'bills' => [
            {
              'id' => bill.id.to_s,
              'emoji' => bill.emoji,
              'reserveTargetInCents' => bill.amount_in_cents,
              'nextUnpaidDueDate' =>
                bill.next_outstanding_bill_payment.due_date.iso8601
            }
          ]
        )
      end
    end
  end
end
