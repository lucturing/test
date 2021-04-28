require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Alerts do
  let!(:user) { create(:user) }
  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end
  let!(:alert) { create(:alert, user: user) }

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class.new(object: nil, context: {}, field: nil).resolve
            .count
        ).to eq 0
      end
    end

    context 'with an authenticated user' do
      it 'returns alerts a user has' do
        expect(subject.resolve.to_a.map { |a| a[:title] }).to match_array(
          [alert.title]
        )
      end

      it 'rolls up admin comment alerts' do
        create(:alert, user: user, event: 'new_admin_comment')
        create(:alert, user: user, event: 'new_admin_comment')
        create(:alert, user: user, event: 'new_admin_comment')
        expect(subject.resolve.to_a.map { |a| a[:title] }).to match_array(
          [alert.title, 'New Messages']
        )
      end
    end
  end

  describe 'integration' do
    let(:account) { create(:account) }
    let(:user) { account.users.first }
    let(:query_string) do
      <<-GRAPHQL
      query alerts {
        alerts {
          id
          event
          subtitle
          title
          status
          source {
            ... on Goal {
              id
              archivedAt
              balanceInCents
              completed
              goalType
              emoji
              nickname
              targetAmountInCents
              targetDate
              transferrableType
            }
            ... on Conversation {
              id
            }
            ... on CheckDeposit {
              id
            }
            ... on Transfer {
              id
            }
          }
        }
      }
      GRAPHQL
    end

    context 'alert type' do
      let(:response) { query(query_string, variables: {}, context: context) }

      describe 'a generic alert' do
        it 'should return the expected response' do
          user.alerts.destroy_all
          a =
            Alert.create(
              event: 'generic',
              title: 'Hi there',
              subtitle: "I'm generic",
              user_id: user.id
            )

          expect(response.data['alerts']).to eq [
               {
                 'id' => a.id.to_s,
                 'event' => a.event,
                 'title' => a.title,
                 'subtitle' => a.subtitle,
                 'source' => nil,
                 'status' => 'active'
               }
             ]
        end
      end

      describe 'a goal alert' do
        it 'should return the expected response' do
          user.alerts.destroy_all
          goal =
            create(
              :goal,
              user_ids: [user.id], nickname: 'hoorah', creator: user
            )
          a =
            Alert.create(
              event: 'goal_completed',
              title: 'Hi there',
              subtitle: 'its complete',
              user_id: user.id,
              source: goal
            )
          expect(response.data['alerts']).to eq [
               {
                 'id' => a.id.to_s,
                 'event' => a.event,
                 'title' => a.title,
                 'subtitle' => a.subtitle,
                 'source' => {
                   'id' => goal.id.to_s,
                   'nickname' => goal.nickname,
                   'archivedAt' => nil,
                   'balanceInCents' => goal.balance_in_cents,
                   'completed' => false,
                   'emoji' => goal.emoji,
                   'goalType' => 'custom',
                   'targetAmountInCents' => goal.target_amount_in_cents,
                   'targetDate' => goal.target_date.to_s,
                   'transferrableType' => 'Goal'
                 },
                 'status' => 'active'
               }
             ]
        end
      end

      describe 'providing a context' do
        let(:query_string) do
          <<-GRAPHQL
            query alerts($alertContext: AlertContextType!) {
              alerts(alertContext: $alertContext) {
                id
                title
                subtitle
                event
                sourceId
                sourceType
                source {
                  ... on Model {
                    id
                  }
                  ... on Goal {
                    nickname
                  }
                  ... on Account {
                    mask
                  }
                }
              }
            }
          GRAPHQL
        end
        let(:response) do
          query(
            query_string,
            variables: { alert_context: 'fyi' }, context: context
          )
        end

        it 'should return the expected response' do
          user.alerts.destroy_all
          goal =
            create(
              :goal,
              user_ids: [user.id], nickname: 'hoorah', creator: user
            )
          a =
            Alert.create(
              event: 'goal_completed',
              title: 'Hi there',
              subtitle: 'its complete',
              user_id: user.id,
              source: goal
            )

          excluded =
            Alert.create(
              event: 'generic',
              title: 'Hi there',
              subtitle: "I'm generic",
              user_id: user.id,
              context: 'actionable'
            )
          expect(response.data['alerts']).to eq [
               {
                 'id' => a.id.to_s,
                 'event' => a.event,
                 'title' => a.title,
                 'subtitle' => a.subtitle,
                 'sourceId' => goal.id.to_s,
                 'sourceType' => goal.class.to_s,
                 'source' => {
                   'id' => goal.id.to_s, 'nickname' => goal.nickname
                 }
               }
             ]
        end
      end

      describe 'providing a context' do
        let(:query_string) do
          <<-GRAPHQL
            query alerts($alertContext: AlertContextType!) {
              alerts(alertContext: $alertContext) {
                id
                title
                subtitle
                event
                sourceId
                sourceType
                source {
                  ... on Model {
                    id
                  }
                  ... on Goal {
                    nickname
                  }
                  ... on Account {
                    mask
                  }
                }
              }
            }
          GRAPHQL
        end
        let(:response) do
          query(
            query_string,
            variables: { alert_context: 'fyi' }, context: context
          )
        end

        it 'should return the expected response' do
          user.alerts.destroy_all
          goal =
            create(
              :goal,
              user_ids: [user.id], nickname: 'hoorah', creator: user
            )
          a =
            Alert.create(
              event: 'goal_completed',
              title: 'Hi there',
              subtitle: 'its complete',
              user_id: user.id,
              source: goal
            )

          excluded =
            Alert.create(
              event: 'generic',
              title: 'Hi there',
              subtitle: "I'm generic",
              user_id: user.id,
              context: 'actionable'
            )
          expect(response.data['alerts']).to eq [
               {
                 'id' => a.id.to_s,
                 'event' => a.event,
                 'title' => a.title,
                 'subtitle' => a.subtitle,
                 'sourceId' => goal.id.to_s,
                 'sourceType' => goal.class.to_s,
                 'source' => {
                   'id' => goal.id.to_s, 'nickname' => goal.nickname
                 }
               }
             ]
        end
      end
    end
  end
end
