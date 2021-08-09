require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::PaymentCompletionEstimate do
  let(:subject) { described_class.new(object: nil, context: {}, field: nil) }

  describe '#resolve' do
    context 'for ACH transfers' do
      let(:params) { { payment_method: 'ach_standard', send_on: Date.current } }
      let(:a_monday) { DateTime.parse('2020-06-01 09:00:00 -0400') }

      it 'uses the completion estimator' do
        Timecop.freeze(a_monday) do
          expect(subject.resolve(params)).to eq(
            adjusted_send_on: Date.current,
            from: 2.days.from_now.to_date,
            to: 3.days.from_now.to_date
          )
        end
      end
    end
  end

  describe 'integration' do
    let(:july_fourth) { Date.parse('2021-07-04') }
    let(:query_string) { <<-GRAPHQL }
      query paymentCompletionEstimate(
        $paymentMethod: PaymentType!, 
        $sendOn: ISO8601Date!
      ) {
        paymentCompletionEstimate(
          paymentMethod: $paymentMethod
          sendOn: $sendOn
        ) {
          adjustedSendOn
          from
          to
        }
      }
      GRAPHQL

    let(:response) do
      query(
        query_string,
        variables: {
          payment_method: 'wire',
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
            'from' => '2021-07-06',
            'to' => '2021-07-07'
          }
        )
      end
    end
  end
end
