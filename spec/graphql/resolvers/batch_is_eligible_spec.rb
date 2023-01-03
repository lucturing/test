require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::BatchIsEligible do
  let(:date) { Date.today.iso8601 }
  let(:subject) { described_class.new(object: nil, context: {}, field: nil) }

  describe '#resolve' do
    it 'returns true if todays standard batch has not been run' do
      expect(subject.resolve(date: date)).to eq true
    end

    it 'returns true if todays sameday batch has not been run' do
      expect(
        subject.resolve(date: date, batch_type: 'sameday_transfers')
      ).to eq true
    end

    it 'returns false if todays batch has been run' do
      BatchTracker.create(
        schedule_date: date,
        batch_type: BatchTracker::STANDARD_TRANSFER_KEY,
        scope: BatchTracker::GLOBAL_BATCH_KEY
      )
      expect(subject.resolve(date: date)).to eq false
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query batchIsEligible($date: ISO8601Date!) {
          batchIsEligible(date: $date)
        }
      GRAPHQL

    let(:response) do
      query(query_string, variables: { date: date }, context: {})
    end

    it 'should return the expected response' do
      expect(response.data['batchIsEligible']).to eq true
    end
  end
end
