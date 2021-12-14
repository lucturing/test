require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::PaymentCompletionEstimate do
  let(:subject) { described_class.new(object: nil, context: {}, field: nil) }
  let!(:account) { create :account }
  let!(:ach_counterparty) { create :counterparty, payment_method: :ach }
  let!(:wire_counterparty) { create :counterparty, payment_method: :wire }
  let!(:check_counterparty) { create :counterparty, payment_method: :check }
  let!(:bill_counterparty) do
    create :bill_counterparty,
           street_address_1: '1 CornBreadison St.',
           account: account,
           creator: account.users.first
  end
  let(:a_monday) { DateTime.parse('2020-06-01 09:00:00 -0400') }

  describe '#resolve' do
    context 'for standard ACH transfers' do
      let(:params) do
        {
          from_id: account.id,
          from_type: 'Account',
          to_id: ach_counterparty.id,
          to_type: 'Counterparty',
          send_on: Date.current
        }
      end

      it 'responds correctly' do
        Timecop.freeze(a_monday) do
          expect(subject.resolve(params)).to have_attributes(
            adjusted_send_on: Date.current,
            start_date: 2.days.from_now.to_date,
            end_date: 3.days.from_now.to_date,
            payment_method: 'ach',
            service: 'standard',
            errors: []
          )
        end
      end
    end

    context 'for sameday ACH transfers' do
      let(:params) do
        {
          from_id: account.id,
          from_type: 'Account',
          to_id: ach_counterparty.id,
          to_type: 'Counterparty',
          send_on: Date.current,
          service: 'sameday'
        }
      end

      it 'responds correctly' do
        Timecop.freeze(a_monday) do
          expect(subject.resolve(params)).to have_attributes(
            adjusted_send_on: Date.current,
            start_date: Date.current,
            end_date: 2.days.from_now.to_date,
            payment_method: 'ach',
            service: 'sameday',
            errors: []
          )
        end
      end
    end

    context 'for check_issue transfers' do
      let(:params) do
        {
          from_id: account.id,
          from_type: 'Account',
          to_id: check_counterparty.id,
          to_type: 'Counterparty',
          send_on: Date.current,
          service: 'sameday',
          process_now: true
        }
      end

      it 'responds correctly' do
        Timecop.freeze(a_monday) do
          expect(subject.resolve(params)).to have_attributes(
            adjusted_send_on: Date.current,
            start_date: 7.days.from_now.to_date,
            end_date: 21.days.from_now.to_date,
            payment_method: 'check_issue',
            service: 'sameday',
            errors: []
          )
        end
      end
    end

    context 'for wire transfers' do
      let(:params) do
        {
          from_id: account.id,
          from_type: 'Account',
          to_id: wire_counterparty.id,
          to_type: 'Counterparty',
          send_on: Date.current,
          service: 'sameday'
        }
      end

      it 'responds correctly' do
        Timecop.freeze(a_monday) do
          expect(subject.resolve(params)).to have_attributes(
            adjusted_send_on: Date.current,
            start_date: Date.current,
            end_date: 1.day.from_now.to_date,
            payment_method: 'wire',
            service: nil,
            errors: []
          )
        end
      end
    end

    context 'for checks' do
      let(:params) do
        {
          from_id: account.id,
          from_type: 'Account',
          to_id: bill_counterparty.id,
          to_type: 'BillCounterparty',
          send_on: Date.current
        }
      end

      it 'responds correctly' do
        Timecop.freeze(a_monday) do
          expect(subject.resolve(params)).to have_attributes(
            adjusted_send_on: Date.current,
            start_date: 7.days.from_now.to_date,
            end_date: 21.days.from_now.to_date,
            payment_method: 'check',
            service: nil,
            errors: []
          )
        end
      end
    end

    context 'not found' do
      let(:params) do
        {
          from_id: account.id,
          from_type: 'Account',
          to_id: BillCounterparty.last.id + 1,
          to_type: 'BillCounterparty',
          send_on: Date.current
        }
      end

      it 'populates errors' do
        Timecop.freeze(a_monday) do
          expect(subject.resolve(params)).to have_attributes(
            adjusted_send_on: nil,
            start_date: nil,
            end_date: nil,
            payment_method: nil,
            service: nil,
            errors: [{ message: 'Could not be found', path: %w[attributes to] }]
          )
        end
      end
    end

    context 'invalid payment' do
      let(:params) do
        {
          from_id: account.id,
          from_type: 'Account',
          to_id: bill_counterparty.id,
          to_type: 'BillCounterparty',
          send_on: Date.current
        }
      end

      before { bill_counterparty.update!(street_address_1: nil) }

      it 'populates errors' do
        Timecop.freeze(a_monday) do
          expect(subject.resolve(params)).to have_attributes(
            adjusted_send_on: nil,
            start_date: nil,
            end_date: nil,
            payment_method: nil,
            service: nil,
            errors: [
              {
                message:
                  "Don't know how to estimate completion for tracked payments",
                path: %w[attributes payment_method]
              }
            ]
          )
        end
      end
    end
  end

  describe 'integration' do
    let(:july_fourth) { Date.parse('2021-07-04') }
    let(:query_string) { <<-GRAPHQL }
      query paymentCompletionEstimate(
        $fromId: ID!,
        $toId: ID!,
        $fromType: String!,
        $toType: String!,
        $sendOn: ISO8601Date!
      ) {
        paymentCompletionEstimate(
          fromId: $fromId
          toId: $toId
          fromType: $fromType
          toType: $toType
          sendOn: $sendOn
        ) {
          adjustedSendOn
          startDate
          endDate
          paymentMethod
          service
          errors {
            path
            message
          }
        }
      }
      GRAPHQL

    let(:response) do
      query(
        query_string,
        variables: {
          from_id: account.id,
          from_type: 'Account',
          to_id: ach_counterparty.id,
          to_type: 'Counterparty',
          send_on: july_fourth.iso8601
        },
        context: {
          current_user: create(:user)
        }
      )
    end

    it 'should return the expected response' do
      Timecop.freeze(july_fourth) do
        expect(response.data).to eq(
          'paymentCompletionEstimate' => {
            'adjustedSendOn' => '2021-07-06',
            'startDate' => '2021-07-08',
            'endDate' => '2021-07-09',
            'errors' => [],
            'paymentMethod' => 'ach',
            'service' => 'standard'
          }
        )
      end
    end
  end
end
