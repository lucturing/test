require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::BudgetTrackings do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: account.users.last)
  end
  let!(:posted) { create(:posted_tran, account: account) }
  let(:month) { Time.now.utc.month }
  let(:year) { Time.now.utc.year }

  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe 'integration' do
    let(:query_string) do
      <<-GRAPHQL
        query budgetTrackings($day: Int, $month: Int!, $year: Int!, $grouping: String!, $frequency: String!) {
          budgetTrackings(day: $day, month: $month, year: $year, grouping: $grouping, frequency: $frequency) {
            id
            frequency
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
            month: month, year: year, grouping: 'spend', frequency: 'month'
          },
          context: context
        )
      end

      context 'an account that hasnt been debited' do
        it 'should return empty' do
          expect(response.data['budgetTrackings']).to eq []
        end
      end

      # context 'an account within the initial 7 days of first debit' do
      #   it 'should return days' do
      #     account.update(first_debited_at: 4.days.ago)
      #     expect(response.data['budgetTrackings'][0]['frequency']).to eq 'day'
      #   end
      # end

      context 'an account outside the initial window' do
        before { account.update(first_debited_at: 1.month.ago) }

        it 'should return the expected response' do
          t = OpenStruct.new(response.data['budgetTrackings'].first)
          expect(t.id).to_not eq nil
          expect(t.grouping).to eq 'spend'
          expect(t.rangeStart).to eq Time.now.utc.beginning_of_month.iso8601
          expect(t.rangeEnd).to eq Time.now.utc.end_of_month.iso8601
          expect(t.budgetAmountInCents).to eq 0
          expect(t.budgetSetByUser).to eq false
          expect(t.amountInCents).to eq posted.amount_in_cents
          expect(t.segments.present?).to eq true
          seg =
            OpenStruct.new(
              t.segments.select do |s|
                s['category']['name'] == posted.category_name
              end.first
            )
          expect(seg.id).to_not eq nil
          expect(seg.category['id']).to eq posted.category_id.to_s
          expect(seg.amountInCents).to eq posted.amount_in_cents
          expect(seg.budgetSetByUser).to eq false
        end
      end
    end
  end
end
