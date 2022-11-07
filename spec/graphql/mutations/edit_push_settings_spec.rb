require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::EditPushSettings do
  let!(:user) { create(:user, :with_partner, :with_account) }
  let!(:team) { user.accounts.first.team }
  let!(:other_team) do
    create(
      :team,
      members: [user],
      accounts: create_list(:account, 1, :without_team)
    )
  end
  let(:team_membership) { user.team_memberships.find_by(team_id: team.id) }
  let(:other_team_membership) do
    user.team_memberships.find_by(team_id: other_team.id)
  end
  let(:ctx) { { current_user: user } }
  let(:params) do
    {
      push_new_charges: true,
      push_balance_updates: true,
      push_partner_alerts: true
    }
  end

  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  before do
    TeamMembership.update_all(
      push_new_charges: false,
      push_balance_updates: false,
      push_partner_alerts: false
    )
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(**params)).to have_attributes(
          push_settings: {},
          errors: [{ path: %w[attributes user], message: 'must be signed in' }]
        )
      end
    end

    context 'with an authenticated user' do
      it 'updates the info on all active team memberships' do
        expect { subject.resolve(**params) }.to(
          change do
              [
                other_team_membership.reload.values_at(
                  :push_new_charges,
                  :push_balance_updates,
                  :push_partner_alerts
                ),
                team_membership.reload.values_at(
                  :push_new_charges,
                  :push_balance_updates,
                  :push_partner_alerts
                )
              ]
            end
            .from([[false, false, false], [false, false, false]])
            .to([[true, true, true], [true, true, true]])
        )
      end

      it 'returns the expected response if successful' do
        expect(subject.resolve(**params)).to have_attributes(
          errors: [],
          push_settings: {
            push_new_charges: true,
            push_balance_updates: true,
            push_partner_alerts: true
          }
        )
      end

      context 'with a specified team' do
        it 'updates the info on only the specified team membership' do
          expect { subject.resolve(**params, team_id: team.id) }.to(
            change do
                [
                  other_team_membership.reload.values_at(
                    :push_new_charges,
                    :push_balance_updates,
                    :push_partner_alerts
                  ),
                  team_membership.reload.values_at(
                    :push_new_charges,
                    :push_balance_updates,
                    :push_partner_alerts
                  )
                ]
              end
              .from([[false, false, false], [false, false, false]])
              .to([[false, false, false], [true, true, true]])
          )
        end
      end
    end
  end

  describe 'integration' do
    let(:gql_string) { <<-GRAPHQL }
      mutation editPushSettings($input: EditPushSettingsInput!) {
        editPushSettings(input: $input) {
          pushSettings {
            pushNewCharges
            pushBalanceUpdates
            pushPartnerAlerts
          }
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
            team_id: team.id,
            push_partner_alerts: true
          }
        },
        context: ctx
      )
    end

    it 'should return the expected response' do
      expect(response.data['editPushSettings']).to match(
        'pushSettings' => {
          'pushNewCharges' => false,
          'pushBalanceUpdates' => false,
          'pushPartnerAlerts' => true
        },
        'errors' => []
      )
    end
  end
end
