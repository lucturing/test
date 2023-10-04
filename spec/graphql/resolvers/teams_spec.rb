require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Teams do
  let!(:bills_feature) { create :team_feature, name: TeamFeature::SMART_BILLS }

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
      let(:account) { user.accounts.first }
      let(:ctx) { { current_user: user } }
      let!(:team) { account.team }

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
    let!(:user) { create :user, :with_partner }
    let(:fbo_account) do
      create :account,
             bank_client: 'fbo',
             owners: [user, user.onboarding_partner]
    end
    let(:miser_account) { create :account, :miser, owners: [user] }
    let!(:team) { fbo_account.team }
    let!(:limited_team) do
      miser_account.team.tap { |t| t.update(feature_limited: true) }
    end
    let!(:waitlist) do
      create(:waitlist, name: 'personal_account', teams: [team])
    end

    let!(:active_card) do
      create :card,
             account: fbo_account,
             user: user,
             status: 'active',
             created_at: 6.months.ago
    end
    let!(:replacement_card) do
      create :card, account: fbo_account, user: user, created_at: 1.day.ago
    end
    let!(:terminated_card) do
      create :card,
             account: fbo_account,
             user: user,
             status: 'terminated',
             created_at: 1.day.ago
    end
    let!(:virtual_card) do
      create :card,
             account: fbo_account,
             user: user,
             modality: 'virtual',
             status: 'active',
             created_at: 6.months.ago
    end

    let(:ctx) { { current_user: user } }

    let(:query_string) { <<-GRAPHQL }
      query teams {
        teams {
          id
          name
          featureLimited
          groupType
          isVip
          members {
            firstName
            zetaPayEligible
            zetaPayAccountId
          }
          accounts {
            id
            physicalCards {
              status
            }
            virtualCardIssuancesLeft
            cards {
              status
              modality
            }
          }
          features
          waitlists
          bankClient
        }
      }
      GRAPHQL

    let(:response) { query(query_string, variables: {}, context: ctx) }

    before { Features::Flipper.new(owner: team, feature: bills_feature).enable }

    let!(:zetapay_account) do
      create :account, :zeta_pay_eligible, :individual, owners: [user]
    end

    it 'should return the expected response' do
      teams = response.data['teams']
      team1 = {
        'id' => team.id.to_s,
        'name' => team.name,
        'featureLimited' => false,
        'groupType' => 'couple',
        'isVip' => false,
        'members' => [
          {
            'firstName' => user.first_name,
            'zetaPayEligible' => true,
            'zetaPayAccountId' => zetapay_account.id.to_s
          },
          {
            'firstName' => user.onboarding_partner.first_name,
            'zetaPayEligible' => false,
            'zetaPayAccountId' => nil
          }
        ],
        'bankClient' => 'fbo',
        'accounts' => [
          {
            'id' => fbo_account.id.to_s,
            'physicalCards' => [
              { 'status' => 'unactivated' },
              { 'status' => 'active' }
            ],
            'virtualCardIssuancesLeft' => 0,
            'cards' =>
              match_array(
                [
                  { 'status' => 'unactivated', 'modality' => 'physical' },
                  { 'status' => 'active', 'modality' => 'physical' },
                  { 'status' => 'active', 'modality' => 'virtual' }
                ]
              )
          }
        ],
        'features' => ['smart_bills'],
        'waitlists' => ['personal_account']
      }
      team2 = {
        'id' => limited_team.id.to_s,
        'name' => limited_team.name,
        'featureLimited' => true,
        'isVip' => false,
        'groupType' => 'couple',
        'bankClient' => 'miser',
        'members' => [
          {
            'firstName' => user.first_name,
            'zetaPayEligible' => true,
            'zetaPayAccountId' => zetapay_account.id.to_s
          }
        ],
        'accounts' => [
          {
            'id' => limited_team.accounts.first.id.to_s,
            'virtualCardIssuancesLeft' => 1,
            'cards' => [],
            'physicalCards' => []
          }
        ],
        'features' => [],
        'waitlists' => []
      }

      team3 = {
        'id' => zetapay_account.team.id.to_s,
        'name' => zetapay_account.team.name,
        'featureLimited' => false,
        'isVip' => false,
        'groupType' => 'individual',
        'bankClient' => 'fbo',
        'members' => [
          {
            'firstName' => user.first_name,
            'zetaPayEligible' => true,
            'zetaPayAccountId' => zetapay_account.id.to_s
          }
        ],
        'accounts' => [
          {
            'id' => zetapay_account.id.to_s,
            'virtualCardIssuancesLeft' => 1,
            'cards' => [],
            'physicalCards' => []
          }
        ],
        'features' => [],
        'waitlists' => []
      }

      expect(teams.sort_by { |t| t[:id] }).to match(
        [team1, team2, team3].sort_by { |t| t[:id] }
      )
    end

    context 'includes terminated cards' do
      let(:query_string) { <<-GRAPHQL }
        query teams {
          teams {
            id
            accounts {
              id
              cards(includeCanceled: true) {
                status
                modality
              }
            }
          }
        }
        GRAPHQL

      it 'should return the expected response' do
        puts response.errors unless response.errors.blank?
        teams = response.data['teams']
        team1_data = {
          'id' => team.id.to_s,
          'accounts' => [
            {
              'id' => fbo_account.id.to_s,
              'cards' =>
                match_array(
                  [
                    { 'status' => 'unactivated', 'modality' => 'physical' },
                    { 'status' => 'active', 'modality' => 'physical' },
                    { 'status' => 'terminated', 'modality' => 'physical' },
                    { 'status' => 'active', 'modality' => 'virtual' }
                  ]
                )
            }
          ]
        }

        team2_data = {
          'id' => limited_team.id.to_s,
          'accounts' => [
            { 'id' => limited_team.accounts.first.id.to_s, 'cards' => [] }
          ]
        }

        team3_data = {
          'id' => zetapay_account.team.id.to_s,
          'accounts' => [{ 'id' => zetapay_account.id.to_s, 'cards' => [] }]
        }

        expect(teams).to match_array([team1_data, team2_data, team3_data])
      end
    end
  end
end
