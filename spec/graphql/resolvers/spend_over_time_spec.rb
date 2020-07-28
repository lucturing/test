require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::SpendOverTime do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let!(:posted) do
    create(:posted_tran, account: account, amount_in_cents: -10_000)
  end
  let!(:credit) do
    create(:posted_tran, account: account, amount_in_cents: 10_000)
  end

  let(:context) { { current_user: user } }

  describe '#resolve' do
    context 'with no logged in user' do
      it 'returns the expected error response' do
        expect(
          described_class.new(object: nil, context: {}, field: nil).resolve
        ).to eq OpenStruct.new(
             segments: [],
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with a logged in user' do
      let(:subject) do
        described_class.new(object: nil, context: context, field: nil)
      end

      it 'defaults to using a range of 7 days ago through today' do
        response = subject.resolve
        expected = []
        s = 7.days.ago
        while s <= Time.now.utc
          expected << s.strftime('%Y-%m-%d')
          s += 1.day
        end
        expect(response.segments.map { |r| r[:date] }).to eq expected
      end

      it 'returns the expected response for the provided time range' do
        expect(
          subject.resolve(
            from: (posted.created_at - 3.days).strftime('%Y-%m-%d'),
            to: posted.created_at.strftime('%Y-%m-%d')
          )
        ).to eq OpenStruct.new(
             errors: [],
             segments: [
               {
                 date: (posted.created_at - 3.days).strftime('%Y-%m-%d'),
                 amount_in_cents: 0
               },
               {
                 date: (posted.created_at - 2.days).strftime('%Y-%m-%d'),
                 amount_in_cents: 0
               },
               {
                 date: (posted.created_at - 1.days).strftime('%Y-%m-%d'),
                 amount_in_cents: 0
               },
               {
                 date: posted.created_at.strftime('%Y-%m-%d'),
                 amount_in_cents: posted.amount_in_cents
               }
             ]
           )
      end
    end
  end

  describe 'integration' do
    let(:query_string) do
      <<-GRAPHQL
      query spendOverTime($from: String, $to: String) {
        spendOverTime(from: $from, to: $to) {
          segments {
            date
            amountInCents
          }
          errors {
            path
            message
          }
        }
      }

      GRAPHQL
    end

    let(:response) do
      query(
        query_string,
        variables: {
          from: (posted.created_at - 3.days).strftime('%Y-%m-%d'),
          to: posted.created_at.strftime('%Y-%m-%d')
        },
        context: context
      )
    end

    it 'should return the expected response' do
      expected_segments = [
        {
          'date' => (posted.created_at - 3.days).strftime('%Y-%m-%d'),
          'amountInCents' => 0
        },
        {
          'date' => (posted.created_at - 2.days).strftime('%Y-%m-%d'),
          'amountInCents' => 0
        },
        {
          'date' => (posted.created_at - 1.days).strftime('%Y-%m-%d'),
          'amountInCents' => 0
        },
        {
          'date' => posted.created_at.strftime('%Y-%m-%d'),
          'amountInCents' => posted.amount_in_cents
        }
      ]

      # binding.pry
      d = response.data['spendOverTime']
      expect(d['errors']).to eq []
      expect(d['segments']).to eq expected_segments
    end
  end
end
