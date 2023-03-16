require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::BillSuggestions do
  let_it_be(:account) { create(:account) }
  let_it_be(:user) { account.users.first }
  let_it_be(:cp) do
    create(
      :counterparty,
      creator: user,
      plaid_access_token: 'abc123',
      linked: true
    )
  end
  let_it_be(:item) do
    RecurringItemStream.create(
      merchant_name: 'HighTown Medical Marijuana',
      last_amount_in_cents: 9999,
      average_amount_in_cents: 5680,
      description: 'The best bud in Alaska',
      frequency: 'MONTHLY',
      last_date: 1.week.ago.to_date,
      stream_id: SecureRandom.hex,
      source: cp
    )
  end
  let(:presented) { BillSuggestion.new(plaid_recurring_stream: item) }
  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class.new(object: nil, context: {}, field: nil).resolve
        ).to eq []
      end
    end

    context 'with an authenticated user' do
      context 'no source querying' do
        it 'returns expected bill suggestions' do
          response = subject.resolve

          expect(response.map(&:item)).to eq [item]
        end
      end

      context 'querying by a source with suggestions' do
        it 'returns expected bill suggestions' do
          response =
            subject.resolve(
              sources: [OpenStruct.new(obj_type: 'Counterparty', obj_id: cp.id)]
            )

          expect(response.map(&:item)).to eq [item]
        end
      end

      describe 'by team with items for account' do
        let_it_be(:account_item) do
          RecurringItemStream.create(
            merchant_name: 'HighTown Medical Marijuana',
            last_amount_in_cents: 9999,
            average_amount_in_cents: 5680,
            description: 'The best bud in Alaska',
            frequency: 'MONTHLY',
            last_date: 1.week.ago.to_date,
            stream_id: SecureRandom.hex,
            source: account
          )
        end

        it 'returns expected bill suggestions' do
          response = subject.resolve(team_id: account.team.id)

          expect(response.map(&:item)).to match_array([item, account_item])
        end
      end

      context 'querying by a source without suggestions' do
        it 'returns expected bill suggestions' do
          item.update(source: create(:counterparty, creator: user))
          response =
            subject.resolve(
              sources: [OpenStruct.new(obj_type: 'Counterparty', obj_id: cp.id)]
            )

          expect(response).to eq []
        end
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query billSuggestions {
          billSuggestions {
            id
            amountInCents
            name
            lastDate
            frequency
            dayOne
            dayTwo
            monthOne
            monthTwo
            startsOn
            category
            source {
              ... on Counterparty {
                id
                name
              }
              ... on Account {
                id
              }
            }
          }
        }
      GRAPHQL

    context 'account type' do
      let(:response) { query(query_string, variables: {}, context: context) }

      it 'should return the expected response' do
        expect(response.data['billSuggestions']).to eq(
          [
            {
              'id' => item.id.to_s,
              'amountInCents' => presented.amount_in_cents,
              'name' => item.merchant_name,
              'lastDate' => presented.last_date.iso8601,
              'frequency' => presented.frequency,
              'dayOne' => presented.day_one,
              'dayTwo' => presented.day_two,
              'monthOne' => presented.month_one,
              'monthTwo' => presented.month_two,
              'startsOn' => presented.starts_on.iso8601,
              'category' => presented.category,
              'source' => {
                'id' => cp.id.to_s,
                'name' => cp.name
              }
            }
          ]
        )
      end
    end
  end
end
