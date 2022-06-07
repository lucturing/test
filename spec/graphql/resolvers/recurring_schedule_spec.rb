require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::RecurringSchedule do
  let!(:user) { create(:user) }
  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    it 'returns the expected monthly schedule' do
      Timecop.freeze(Date.parse('2022-06-07 00:00:00')) do
        expect(
          subject
            .resolve(day_one: 7, frequency: 'monthly', stops_on: '2022-09-04')
            .map { |d| d.strftime('%Y-%m-%d') }
        ).to eq %w[2022-06-07 2022-07-07 2022-08-07]
      end
    end

    it 'exceeds the nominal schedule range for a far out stopsOn date' do
      Timecop.freeze(Date.parse('2022-06-07 00:00:00')) do
        expect(
          subject
            .resolve(day_one: 7, frequency: 'monthly', stops_on: '2065-09-20')
            .last
            .strftime('%Y-%m-%d')
        ).to eq '2065-09-07'
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
    query recurringSchedule(
      $dayOne: Int!
      $dayTwo: Int
      $monthOne: Int
      $monthTwo: Int
      $startsOn: String
      $stopsOn: String
      $frequency: String!
    ) {
      recurringSchedule(
        dayOne: $dayOne
        dayTwo: $dayTwo
        monthOne: $monthOne
        monthTwo: $monthTwo
        startsOn: $startsOn
        stopsOn: $stopsOn
        frequency: $frequency
      )
    }
      GRAPHQL

    let(:response) do
      query(
        query_string,
        variables: {
          dayOne: 7,
          frequency: 'monthly'
        },
        context: context
      )
    end

    it 'should return the expected response' do
      Timecop.freeze(Date.parse('2022-06-07 00:00:00')) do
        expect(response.data['recurringSchedule'][0]).to eq Date.parse(
             '2022-06-07'
           ).iso8601
      end
    end
  end
end
