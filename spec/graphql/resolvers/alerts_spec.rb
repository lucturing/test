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
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve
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

      context 'when pagination params are provided' do
        let!(:oldest_alert) do
          create :alert, user: user, created_at: 10.days.ago
        end
        let!(:old_alert_1) { create :alert, user: user, created_at: 9.days.ago }
        let!(:old_alert_2) { create :alert, user: user, created_at: 8.days.ago }
        let!(:old_alert_3) { create :alert, user: user, created_at: 7.days.ago }
        let!(:old_alert_4) { create :alert, user: user, created_at: 6.days.ago }
        let!(:today_alert) do
          create :alert, user: user, created_at: Time.current
        end
        let!(:today_alert_2) do
          create :alert, user: user, created_at: Time.current
        end

        it 'returns the correct records' do
          expect(
            subject.resolve(page: 1, per_page: 2).to_a.map { |a| a[:id] }
          ).to match_array([today_alert_2.id.to_s, today_alert.id.to_s])
        end
      end
    end
  end

  describe 'integration' do
    let(:account) { create(:account) }
    let(:user) { account.users.first }
    let(:query_string) { <<-GRAPHQL }
      query alerts {
        alerts {
          id
          event
          subtitle
          title
          status
          team {
            id
            name
            avatar { url }
          }
          source {
            ... on Model {
              id
            }
            ... on Goal {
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
            ... on PaydayInstance {
              id
            }
          }
        }
      }
      GRAPHQL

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
                 'team' => nil,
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
              user_ids: [user.id],
              nickname: 'hoorah',
              creator: user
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
                 'team' => nil,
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

      describe 'user can access rollups v2' do
        let(:context) { { current_user: user, app_version: '2.7.5' } }
        let(:query_string) { <<-GRAPHQL }
            query alerts {
              alerts {
                id
                title
                subtitle
                event
                sourceId
                sourceType
                alertContext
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
        let(:response) { query(query_string, variables: {}, context: context) }

        it 'should return the expected response' do
          user.alerts.destroy_all
          goal =
            create(
              :goal,
              user_ids: [user.id],
              nickname: 'hoorah',
              creator: user
            )

          a =
            create(
              :alert,
              title: 'Hi there',
              subtitle: 'its complete',
              event: 'goal_completed',
              source: goal,
              user: user,
              created_at: Date.current
            )

          a2 = create(:alert, :actionable, user: user, created_at: 1.day.ago)

          a3 =
            create(
              :alert,
              :informative,
              user: user,
              actioned_at: 2.days.ago,
              created_at: 2.days.ago
            )
          excluded =
            create(:alert, :actionable, :expired, title: 'Expired', user: user)
          other_excluded =
            create(
              :alert,
              :actionable,
              title: 'Archived Team',
              user: user,
              team: create(:team, archived_at: Date.current)
            )
          ancient_alert =
            create(
              :alert,
              user: user,
              title: 'Ancient History',
              created_at: 91.days.ago
            )

          expect(response.data['alerts']).to eq [
               {
                 'id' => a.id.to_s,
                 'event' => a.event,
                 'title' => a.title,
                 'subtitle' => a.subtitle,
                 'sourceId' => goal.id.to_s,
                 'sourceType' => goal.class.to_s,
                 'alertContext' => 'fyi',
                 'source' => {
                   'id' => goal.id.to_s,
                   'nickname' => goal.nickname
                 }
               },
               {
                 'id' => a2.id.to_s,
                 'event' => a2.event,
                 'title' => a2.title,
                 'subtitle' => a2.subtitle,
                 'sourceId' => nil,
                 'sourceType' => nil,
                 'alertContext' => 'todo',
                 'source' => nil
               },
               {
                 'id' => a3.id.to_s,
                 'event' => a3.event,
                 'title' => a3.title,
                 'subtitle' => a3.subtitle,
                 'sourceId' => nil,
                 'sourceType' => nil,
                 'alertContext' => 'fyi',
                 'source' => nil
               }
             ]
        end
      end
    end
  end
end
