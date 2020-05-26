require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Goals do
  let!(:user) { create(:user) }
  let(:partner) { create(:user) }
  let!(:goal) { create(:goal, user_ids: [user.id, partner.id], creator: user) }
  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class.new(object: nil, context: {}, field: nil).resolve
        ).to eq Goal.none
      end
    end

    context 'with an authenticated user' do
      it 'returns accounts a user has' do
        expect(subject.resolve.to_a).to eq [goal]
      end
    end
  end

  describe 'integration' do
    let(:query_type) { 'currentUser' }
    let(:query_string) do
      <<-GRAPHQL
        query goals {
          goals(includeArchived: true) {
            id
            archivedAt
            archiver {
              id
            }
            goalType
            nickname
            targetAmountInCents
            targetDate
            autosave
            autoFrequency
            autoDayOne
            autoDayTwo
            autoMonthOne
            autoMonthTwo
            autoStartDate
            autoSource {
              id
            }
            creator {
              id
            }
          }
        }
      GRAPHQL
    end

    context 'goal type' do
      let(:response) { query(query_string, variables: {}, context: context) }

      it 'should return the expected response' do
        t = Time.now.utc
        goal.update(
          archived_at: t,
          archiver: user,
          goal_type: 'savings',
          nickname: 'my goal',
          target_amount_in_cents: 123,
          target_date: t,
          autosave: false,
          auto_frequency: 'weekly',
          auto_day_one: 1,
          auto_day_two: 2,
          auto_month_one: 1,
          auto_month_two: 6,
          auto_start_date: t,
          creator: user
        )
        g = OpenStruct.new(response.data['goals'][0])
        expect(g.id).to eq goal.id.to_s
        expect(g.archivedAt.to_time.to_i).to eq t.to_i
        expect(g.archiver['id']).to eq user.id.to_s
        expect(g.goalType).to eq 'savings'
        expect(g.nickname).to eq 'my goal'
        expect(g.targetAmountInCents).to eq 123
        expect(g.targetDate.to_date).to eq t.to_date
        expect(g.autosave).to eq false
        expect(g.autoFrequency).to eq 'weekly'
        expect(g.autoDayOne).to eq 1
        expect(g.autoDayTwo).to eq 2
        expect(g.autoMonthOne).to eq 1
        expect(g.autoMonthTwo).to eq 6
        expect(g.autoStartDate.to_date).to eq t.to_date
        expect(g.creator['id']).to eq user.id.to_s
      end
    end
  end
end
