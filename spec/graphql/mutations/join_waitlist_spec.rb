require 'rails_helper'

describe Mutations::JoinWaitlist do
  include GraphQL::TestHelpers
  let!(:plan) { create(:subscription_plan, code: 'tier_2_monthly') }

  let!(:waitlist) { Waitlist.create(name: 'personal_account') }
  let!(:other_waitlist) { Waitlist.create(name: 'automation_plus') }
  let!(:automation_feature) do
    create(:team_feature, name: 'paycheck_automation')
  end
  let!(:automation_plan) do
    create(
      :subscription_plan,
      code: 'automation_plus_monthly_joint',
      amount_in_cents: 1000
    )
  end
  let!(:user) { create(:user) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(list: 'personal_account')).to eq OpenStruct.new(
             user: nil,
             team: nil,
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with an authenticated user' do
      it 'returns an error if the waitlist cant be found' do
        expect(subject.resolve(list: 'crazy')).to eq OpenStruct.new(
             user: nil,
             team: nil,
             errors: [{ path: %w[attributes list], message: 'does not exist' }]
           )
      end

      it 'creates the waitlist membership with the correct response if valid' do
        expect(subject.resolve(list: 'personal_account')).to eq OpenStruct.new(
             user: user.reload,
             team: nil,
             errors: []
           )
      end

      it 'returns a successful response if the user is already enrolled' do
        user.waitlist_signups.create(waitlist: waitlist)
        expect(subject.resolve(list: 'personal_account')).to eq OpenStruct.new(
             user: user.reload,
             team: nil,
             errors: []
           )
      end

      context 'team is specified' do
        let!(:team) { create(:team, members: [user]) }

        it 'returns an error if the team cant be found' do
          expect(
            subject.resolve(list: 'personal_account', team_id: 123)
          ).to eq OpenStruct.new(
               user: nil,
               team: nil,
               errors: [
                 { path: %w[attributes team], message: 'does not exist' }
               ]
             )
        end

        it 'returns a successful response if the team is found' do
          expect(
            subject.resolve(list: 'personal_account', team_id: team.id)
          ).to eq OpenStruct.new(user: user.reload, team: team, errors: [])
        end

        it 'adds the team to the waitlist' do
          subject.resolve(list: 'personal_account', team_id: team.id)
          expect(team.reload.waitlists).to include waitlist
        end

        context 'account has a paycheck suggestion' do
          let!(:account) { create(:account, team: team) }
          let!(:recurring_item_stream) do
            create(:recurring_item_stream, source: account, flow: 'paycheck')
          end

          it 'does not enable the paycheck automation feature for the team' do
            expect {
              subject.resolve(list: 'automation_plus', team_id: team.id)
            }.to_not change { team.reload.enabled_features.pluck(:name) }
          end
        end

        context 'team contains VIP account(s)' do
          let!(:account) { create(:account, :vip, team: team) }

          context 'account on the team does not have a paycheck suggestion' do
            it 'does not enable the paycheck automation feature for the team' do
              expect {
                subject.resolve(list: 'automation_plus', team_id: team.id)
              }.to_not change { team.reload.enabled_features.pluck(:name) }
            end
          end

          context 'account has a paycheck suggestion' do
            let!(:recurring_item_stream) do
              create(:recurring_item_stream, source: account, flow: 'paycheck')
            end
            # it 'enables the paycheck automation feature for the team' do
            #   expect do
            #     subject.resolve(list: 'automation_plus', team_id: team.id)
            #   end.to change { team.reload.enabled_features.pluck(:name) }
            #     .from([])
            #     .to([TeamFeature::PAYCHECK_AUTOMATION])
            # end
          end
        end

        context 'user is a CAB member' do
          let!(:user) { create(:user, is_cab: true) }

          context 'account on the team does not have a paycheck suggestion' do
            let(:account) { create(:account, team: team) }

            it 'does not enable the paycheck automation feature for the team' do
              expect {
                subject.resolve(list: 'automation_plus', team_id: team.id)
              }.to_not change { team.reload.enabled_features.pluck(:name) }
            end
          end

          context 'account on the team has a paycheck suggestion' do
            let(:account) { create(:account, team: team) }
            let!(:recurring_item_stream) do
              create(:recurring_item_stream, source: account, flow: 'paycheck')
            end

            # it 'enables the paycheck automation feature for the team' do
            #   expect do
            #     subject.resolve(list: 'automation_plus', team_id: team.id)
            #   end.to change { team.reload.enabled_features.pluck(:name) }
            #     .from([])
            #     .to([TeamFeature::PAYCHECK_AUTOMATION])
            # end
          end
        end
      end

      context 'metadata is specified' do
        it 'adds the metadata to the waitlist signup' do
          subject.resolve(
            list: 'personal_account',
            metadata: {
              'foo' => 'bar'
            }
          )
          expect(user.reload.waitlist_signups.first.metadata).to eq(
            'foo' => 'bar'
          )
        end
      end
    end
  end

  describe 'integration' do
    let(:gql_string) { <<-GRAPHQL }
      mutation joinWaitlist($input: JoinWaitlistInput!) {
        joinWaitlist(input: $input) {
          user { id }
          team { id }
          errors {
            path
            message
          }
        }
      }
    GRAPHQL

    let(:response) do
      mutation(
        gql_string,
        variables: {
          input: {
            list: 'personal_account'
          }
        },
        context: ctx
      )
    end

    it 'should return the expected response' do
      expect(response.data['joinWaitlist']).to match(
        'user' => {
          'id' => user.id.to_s
        },
        'team' => nil,
        'errors' => []
      )
    end
  end
end
