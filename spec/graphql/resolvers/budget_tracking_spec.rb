require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::BudgetTracking do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: account.users.last)
  end
  let!(:posted) { create(:posted_tran, account: account) }
  let(:range_start) { 1.month.ago.iso8601 }
  let(:range_end) { Time.now.utc.iso8601 }

  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe 'integration' do
    let(:query_string) do
      <<-GRAPHQL
        query budgetTracking($rangeStart: String!, $rangeEnd: String!, $grouping: String!) {
          budgetTracking(rangeStart: $rangeStart, rangeEnd: $rangeEnd, grouping: $grouping) {
            id
            grouping
            rangeStart
            rangeEnd
            budgetAmountInCents
            budgetSetByUser
            amountInCents
            segments {
              id
              amountInCents
              budgetAmountInCents
              budgetSetByUser
              category {
                id
                name
              }
            }
          }
        }
      GRAPHQL
    end

    context 'budgetTracking type' do
      let(:response) do
        query(
          query_string,
          variables: {
            range_start: range_start, range_end: range_end, grouping: 'spend'
          },
          context: context
        )
      end

      it 'should return the expected response' do
        t = OpenStruct.new(response.data['budgetTracking'])
        expect(t.id).to_not eq nil
        expect(t.grouping).to eq 'spend'
        expect(t.rangeStart).to eq DateTime.parse(range_start).iso8601
        expect(t.rangeEnd).to eq DateTime.parse(range_end).iso8601
        expect(t.budgetAmountInCents).to eq 0
        expect(t.budgetSetByUser).to eq false
        expect(t.amountInCents).to eq posted.amount_in_cents
        expect(t.segments.present?).to eq true
        seg =
          OpenStruct.new(
            t.segments.select { |s| s['id'] == posted.category_name }.first
          )
        expect(seg.id).to eq posted.category_name
        expect(seg.category['id']).to eq posted.category_id.to_s
        expect(seg.amountInCents).to eq posted.amount_in_cents
        expect(seg.budgetSetByUser).to eq false
      end
    end
  end
end
