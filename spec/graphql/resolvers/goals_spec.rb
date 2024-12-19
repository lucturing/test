require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Goals do
  let!(:user) { create(:user, :with_partner, :with_account) }
  let(:partner) { user.onboarding_partner }
  let!(:goal) do
    create(:goal, emoji: '🌺', account: user.main_account, creator: user)
  end

  let!(:soft_archived_goal) do
    create(
      :goal,
      soft_archived_at: 1.hours.ago,
      emoji: '🥐',
      account: user.main_account,
      creator: user
    )
  end

  let!(:archived_goal) do
    create(
      :goal,
      archived_at: 1.hours.ago,
      emoji: '🤷‍♀️',
      account: user.main_account,
      creator: user
    )
  end
  let!(:automation) do
    create(
      :automation,
      activated_at: Time.current
    ).tap do |a|
      create(
        :automation_rule,
        automation: a
      ).tap do |rule|
        create(
          :automation_disbursement,
          source: rule,
          amount_in_cents: 100,
          target: goal
        )
      end
    end
  end
  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context:, field: nil)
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
      it 'returns all goals a user has' do
        expect(subject.resolve(filter: 'all')).to(
          match_array([goal, soft_archived_goal, archived_goal])
        )
      end

      it 'returns soft archived goals' do
        expect(subject.resolve(filter: 'soft')).to eq [soft_archived_goal]
      end

      it 'returns hard archived goals' do
        expect(subject.resolve(filter: 'hard')).to eq [archived_goal]
      end

      it 'defaults to active goals' do
        expect(subject.resolve).to eq [goal]
      end
    end
  end

  describe 'integration' do
    let(:query_type) { 'currentUser' }
    let(:query_string) { <<-GRAPHQL }
        query goals {
          goals {
            id
            archivedAt
            archiver {
              id
            }
            goalType
            emoji
            nickname
            targetAmountInCents
            targetDate
            creator {
              id
            }
            conversation {
              id
            }
            comments {
              id
              body
              createdAt
              strippedBody
              format
              asset {
                url
                type
              }
              linkTarget
            }
            position
            incomingAutomations {
              id
            }
            incomingContributions {
              contributionType
            }
          }
        }
    GRAPHQL

    context 'goal type' do
      let(:response) { query(query_string, variables: {}, context:) }
      let!(:convo) { create :conversation, source: goal }
      let!(:comment) { create :comment, conversation: convo, body: 'hi there' }

      it 'should return the expected response' do
        t = Time.now.utc
        goal.update(
          purpose: 'savings',
          nickname: 'my goal',
          target_amount_in_cents: 123,
          target_date: t,
          creator: user
        )

        g = OpenStruct.new(response.data['goals'][0])
        expect(g.id).to eq goal.id.to_s
        expect(g.goalType).to eq 'savings'
        expect(g.emoji).to eq '🌺'
        expect(g.nickname).to eq 'my goal'
        expect(g.targetAmountInCents).to eq 123
        expect(g.targetDate.to_date).to eq t.to_date
        expect(g.creator['id']).to eq user.id.to_s
        expect(g.conversation['id']).to eq(convo.id.to_s)
        expect(g.comments.first['body']).to eq('hi there')
        expect(g.position).to eq(-1)
        expect(g.incomingAutomations).to eq([{ 'id' => automation.id.to_s }])
        expect(g.incomingContributions).to eq([{ 'contributionType' => 'Automation' }])
      end

      it 'returns the default last position if the goal doesnt have a position' do
        goal.subaccount_user_preferences.destroy_all
        g = OpenStruct.new(response.data['goals'][0])
        expect(g.position).to eq 100
      end
    end
  end
end
