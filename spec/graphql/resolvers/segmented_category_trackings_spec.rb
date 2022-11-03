require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::SegmentedCategoryTrackings do
  let(:user) { create :user, :with_account }
  let(:context) { { current_user: user } }
  let(:category) { Category.for_user(user).spend.first }
  let!(:month_tracking) do
    category.category_trackings.create(
      creator: user,
      last_editor: user,
      amount_in_cents: 100,
      scope: 'month'
    )
  end
  let!(:week_tracking) do
    category.category_trackings.create(
      creator: user,
      last_editor: user,
      amount_in_cents: 20,
      scope: 'week'
    )
  end

  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class.new(object: nil, context: {}, field: nil).resolve
        ).to eq OpenStruct.new(id: nil, month: [], week: [])
      end
    end

    context 'with an authenticated user' do
      it 'returns categories trackings a user has for each scope' do
        d = subject.resolve
        expect(d.month).to eq [month_tracking]
        expect(d.week).to eq [week_tracking]
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query segmentedCategoryTrackings {
          segmentedCategoryTrackings {
            month {
              id
              amountInCents
            }
            week {
              id
              amountInCents
            }
          }
        }
      GRAPHQL

    context 'category trackings view type' do
      let(:response) { query(query_string, variables: {}, context: context) }

      it 'should return the expected response' do
        d = response.data['segmentedCategoryTrackings']
        expect(d['month'][0]['id']).to eq month_tracking.id.to_s
        expect(d['week'][0]['id']).to eq week_tracking.id.to_s
      end
    end
  end
end
