require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::BillSchedule do
  let(:admin) { create(:admin) }
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:context) { { current_admin: admin } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  let!(:bill) do
    create(
      :bill,
      day_one: 8,
      name: 'food',
      amount_in_cents: 100,
      frequency: 'monthly',
      account: account,
      creator: user,
      starts_on: Time.parse('Mon, 08 Mar 2021')
    )
  end

  let!(:schedule) { RecurringSchedule.new(obj: bill) }

  let!(:expected_response) do
    %w[
      2021-03-08
      2021-04-08
      2021-05-08
      2021-06-08
      2021-07-08
      2021-08-08
      2021-09-08
      2021-10-08
      2021-11-08
      2021-12-08
      2022-01-08
      2022-02-08
    ].map { |d| Date.parse(d) }
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve(bill_id: bill.id)
        ).to eq nil
      end
    end

    context 'with an authenticated user' do
      it 'expects an argument' do
        expect { subject.resolve }.to raise_error ArgumentError
        expect { subject.resolve(bill_id: bill.id) }.to_not raise_error
      end

      it 'returns the expected dates for a monthly bill schedule' do
        Timecop.freeze(bill.starts_on - 1.day) do
          r = subject.resolve(bill_id: bill.id)
          expect(r).to eq expected_response
        end
      end
    end
  end

  describe 'integration' do
    let(:query_type) { 'currentAdmin' }
    let(:query_string) { <<-GRAPHQL }
            query adminBillSchedule($billId: ID!) {
              adminBillSchedule(billId: $billId) 
            }
          GRAPHQL

    context 'schedule type' do
      let(:response) do
        query(query_string, variables: { bill_id: bill.id }, context: context)
      end

      it 'should return the expected response' do
        Timecop.freeze(bill.starts_on - 1.day) do
          expect(response.data['adminBillSchedule']).to eq(
            expected_response.map(&:iso8601)
          )
        end
      end
    end
  end
end
