require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Teams do
  describe '#resolve' do
    let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an empty response' do
        expect(subject.resolve).to eq Team.none
      end
    end

    context 'with an authenticated user' do
      let!(:user) do
        create :user,
               :with_account,
               :with_partner,
               account_bank_client: Vault::Client::TP_MISER_KEY
      end
      let(:ctx) { { current_user: user } }
      let!(:team) do
        create :team, members: user.main_account.users, accounts: user.accounts
      end

      it 'returns the users team' do
        expect(subject.resolve).to eq [team]
      end

      context 'user is on a feature limited team & a fully active team' do
        let!(:limited_team) do
          create :team,
                 feature_limited: true,
                 members: user.main_account.users,
                 accounts: user.accounts
        end

        it 'returns the users teams' do
          expect(subject.resolve).to eq [team, limited_team]
        end
      end
    end
  end

  describe 'integration' do
    let(:fbo_account) { create :account, bank_client: 'fbo', owners: [user] }
    let!(:user) do
      create :user,
             :with_account,
             :with_partner,
             account_bank_client: Vault::Client::TP_MISER_KEY
    end
    let(:ctx) { { current_user: user } }
    let!(:team) do
      create :team, members: [user, user.partner], accounts: [fbo_account]
    end
    let!(:limited_team) do
      create :team,
             feature_limited: true,
             members: [user],
             accounts: user.accounts.miser
    end

    let(:query_string) { <<-GRAPHQL }
      query teams {
        teams {
          id
          name
          featureLimited
          members {
            firstName
          }
          accounts {
            id
          }
          bankClient
        }
      }
      GRAPHQL

    let(:response) { query(query_string, variables: {}, context: ctx) }

    it 'should return the expected response for a scheduled payment' do
      teams = response.data['teams']
      expect(teams).to eq(
        [
          {
            'id' => team.id.to_s,
            'name' => team.name,
            'featureLimited' => false,
            'members' => [
              { 'firstName' => user.first_name },
              { 'firstName' => user.partner.first_name }
            ],
            'bankClient' => 'fbo',
            'accounts' => [{ 'id' => fbo_account.id.to_s }]
          },
          {
            'id' => limited_team.id.to_s,
            'name' => limited_team.name,
            'featureLimited' => true,
            'bankClient' => 'miser',
            'members' => [{ 'firstName' => user.first_name }],
            'accounts' => [{ 'id' => user.accounts.miser.first.id.to_s }]
          }
        ]
      )
    end
  end
end
