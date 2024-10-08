require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Household do
  let_it_be(:user) { create(:user) }
  let_it_be(:partner) { create(:user) }
  let_it_be(:third_wheel) { create(:user) }
  let_it_be(:fourth_wheel) { create(:user) }
  let_it_be(:joint_account) do
    create(
      :account,
      owners: [user, partner],
      last_available_balance: 123_00,
      last_current_balance: 123_00
    )
  end
  let_it_be(:family_account) do
    create(
      :account,
      owners: [user, partner, third_wheel],
      last_available_balance: 234_00,
      last_current_balance: 234_00
    )
  end
  let_it_be(:user_account) do
    create(
      :account,
      :individual,
      owners: [user],
      last_available_balance: 321_00,
      last_current_balance: 321_00
    )
  end
  let_it_be(:partner_account) do
    create(
      :account,
      :individual,
      owners: [fourth_wheel],
      last_available_balance: 456_00,
      last_current_balance: 456_00
    )
  end
  let_it_be(:other_account) do
    create(
      :account,
      :individual,
      owners: [third_wheel],
      last_available_balance: 99_00,
      last_current_balance: 99_00
    )
  end
  let_it_be(:household) do
    create(
      :household,
      teams:
        [family_account, joint_account, user_account, partner_account].map(
          &:team
        )
    )
  end
  let_it_be(:subscription_plan) { create(:subscription_plan, member_limit: 10) }
  let_it_be(:subscription, reload: true) do
    create(
      :subscription,
      status: 'active',
      subscriber: household,
      subscription_plan:
    )
  end

  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context:, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:context) { { current_user: nil } }

      it 'returns an empty response' do
        expect(subject.resolve(id: household.id)).to eq nil
      end
    end

    context 'with an authenticated user' do
      it 'returns all results' do
        expect(subject.resolve(id: household.id)).to eq household
      end
    end
  end

  describe '#integration' do
    let(:query_string) { <<-GRAPHQL }
        query household($id: ID!) {
          household(id: $id) {
            id
            maxMemberCount
            remainingMemberSlots
            members {
              id
              avatar {
                url
              }
              email
              firstName
              lastName
              name
              householdRole
            }
            teams {
              id
              name
              isVip
              members {
                id
                firstName
                avatarColor
              }
              accounts {
                id
                mask
                balances {
                  totalBalance
                  totalCurrentBalance
                }
                isVip
              }
              avatar {
                url
              }
            }
            usableTeams {
              id
              name
              isVip
              accounts { id }
              avatar { url }
            }
          }
        }
    GRAPHQL

    let(:response) do
      query(query_string, variables: { id: household.id }, context:)
    end

    it 'returns a household' do
      puts response.inspect if response.errors.present?
      expect(response.data['household']).to eq(
        {
          'id' => household.id.to_s,
          'maxMemberCount' => 10,
          'remainingMemberSlots' => 6,
          'members' => [
            {
              'id' => user.id.to_s,
              'avatar' => nil,
              'email' => user.email,
              'firstName' => user.first_name,
              'lastName' => user.last_name,
              'name' => "#{user.first_name} #{user.last_name}",
              'householdRole' => 'manager'
            },
            {
              'id' => partner.id.to_s,
              'avatar' => nil,
              'email' => partner.email,
              'firstName' => partner.first_name,
              'lastName' => partner.last_name,
              'name' => "#{partner.first_name} #{partner.last_name}",
              'householdRole' => 'manager'
            },
            {
              'id' => third_wheel.id.to_s,
              'avatar' => nil,
              'email' => third_wheel.email,
              'firstName' => third_wheel.first_name,
              'lastName' => third_wheel.last_name,
              'name' => "#{third_wheel.first_name} #{third_wheel.last_name}",
              'householdRole' => 'member'
            },
            {
              'id' => fourth_wheel.id.to_s,
              'avatar' => nil,
              'email' => fourth_wheel.email,
              'firstName' => fourth_wheel.first_name,
              'lastName' => fourth_wheel.last_name,
              'name' =>
                "#{fourth_wheel.first_name} #{fourth_wheel.last_name}",
              'householdRole' => 'member'
            }
          ],
          'teams' => [
            {
              'id' => family_account.team.id.to_s,
              'name' => family_account.team.name,
              'isVip' => false,
              'members' => [
                {
                  'id' => user.id.to_s,
                  'firstName' => user.first_name,
                  'avatarColor' => Types::UserType::AVATAR_COLORS[:P1]
                },
                {
                  'id' => partner.id.to_s,
                  'firstName' => partner.first_name,
                  'avatarColor' => Types::UserType::AVATAR_COLORS[:P2]
                },
                {
                  'id' => third_wheel.id.to_s,
                  'firstName' => third_wheel.first_name,
                  'avatarColor' => Types::UserType::AVATAR_COLORS[:P3]
                }
              ],
              'accounts' => [
                {
                  'id' => family_account.id.to_s,
                  'mask' => family_account.mask.to_s,
                  'balances' => {
                    'totalBalance' => 234_00,
                    'totalCurrentBalance' => 234_00
                  },
                  'isVip' => false
                }
              ],
              'avatar' => nil
            },
            {
              'id' => joint_account.team.id.to_s,
              'name' => joint_account.team.name,
              'isVip' => false,
              'members' => [
                {
                  'id' => user.id.to_s,
                  'firstName' => user.first_name,
                  'avatarColor' => Types::UserType::AVATAR_COLORS[:P1]
                },
                {
                  'id' => partner.id.to_s,
                  'firstName' => partner.first_name,
                  'avatarColor' => Types::UserType::AVATAR_COLORS[:P2]
                }
              ],
              'accounts' => [
                {
                  'id' => joint_account.id.to_s,
                  'mask' => joint_account.mask.to_s,
                  'balances' => {
                    'totalBalance' => 123_00,
                    'totalCurrentBalance' => 123_00
                  },
                  'isVip' => false
                }
              ],
              'avatar' => nil
            },
            {
              'id' => user_account.team.id.to_s,
              'name' => user_account.team.name,
              'isVip' => false,
              'members' => [
                {
                  'id' => user.id.to_s,
                  'firstName' => user.first_name,
                  'avatarColor' => Types::UserType::AVATAR_COLORS[:P1]
                }
              ],
              'accounts' => [
                {
                  'id' => user_account.id.to_s,
                  'mask' => user_account.mask.to_s,
                  'balances' => {
                    'totalBalance' => 321_00,
                    'totalCurrentBalance' => 321_00
                  },
                  'isVip' => false
                }
              ],
              'avatar' => nil
            },
            {
              'id' => partner_account.team.id.to_s,
              'name' => 'Member account',
              'members' => [],
              'isVip' => false,
              'accounts' => [],
              'avatar' => nil
            }
          ],
          'usableTeams' => [
            {
              'id' => family_account.team.id.to_s,
              'accounts' => [{ 'id' => family_account.id.to_s }],
              'avatar' => nil,
              'isVip' => false,
              'name' => family_account.team.name
            },
            {
              'id' => joint_account.team.id.to_s,
              'accounts' => [{ 'id' => joint_account.id.to_s }],
              'avatar' => nil,
              'isVip' => false,
              'name' => joint_account.team.name
            },
            {
              'id' => user_account.team.id.to_s,
              'accounts' => [{ 'id' => user_account.id.to_s }],
              'avatar' => nil,
              'isVip' => false,
              'name' => user_account.team.name
            }
          ]
        }
      )
    end

    context 'on the free tier' do
      before do
        subscription.update(status: 'canceled', canceled_at: Time.zone.now,
                            canceler: user)
      end
      let(:query_string) { <<-GRAPHQL }
      query household($id: ID!) {
        household(id: $id) {
          id
          freeTrialMaxMemberCount
          freeTrialMaxAccountCount
          maxMemberCount
          remainingMemberSlots
          maxAccountCount
          remainingAccountSlots
    }
      }
      GRAPHQL

      it 'returns a household with the expected limits' do
        puts response.inspect if response.errors.present?

        expect(response.data['household']).to eq(
          {
            'id' => household.id.to_s,
            'freeTrialMaxMemberCount' => 2,
            'freeTrialMaxAccountCount' => 3,
            'maxMemberCount' => 2,
            'remainingMemberSlots' => 0,
            'maxAccountCount' => 3,
            'remainingAccountSlots' => 0
          }
        )
      end
    end

    context 'with a non-manager user' do
      let(:context) { { current_user: third_wheel } }

      it 'returns a household' do
        puts response.inspect if response.errors.present?

        expect(response.data['household']).to eq(
          {
            'id' => household.id.to_s,
            'maxMemberCount' => 10,
            'remainingMemberSlots' => 6,
            'members' => [
              {
                'id' => user.id.to_s,
                'avatar' => nil,
                'email' => user.email,
                'firstName' => user.first_name,
                'lastName' => user.last_name,
                'name' => "#{user.first_name} #{user.last_name}",
                'householdRole' => 'manager'
              },
              {
                'id' => partner.id.to_s,
                'avatar' => nil,
                'email' => partner.email,
                'firstName' => partner.first_name,
                'lastName' => partner.last_name,
                'name' => "#{partner.first_name} #{partner.last_name}",
                'householdRole' => 'manager'
              },
              {
                'id' => third_wheel.id.to_s,
                'avatar' => nil,
                'email' => third_wheel.email,
                'firstName' => third_wheel.first_name,
                'lastName' => third_wheel.last_name,
                'name' =>
                  "#{third_wheel.first_name} #{third_wheel.last_name}",
                'householdRole' => 'member'
              }
            ],
            'teams' => [
              {
                'id' => family_account.team.id.to_s,
                'name' => family_account.team.name,
                'isVip' => false,
                'members' => [
                  {
                    'id' => user.id.to_s,
                    'firstName' => user.first_name,
                    'avatarColor' => Types::UserType::AVATAR_COLORS[:P2]
                  },
                  {
                    'id' => partner.id.to_s,
                    'firstName' => partner.first_name,
                    'avatarColor' => Types::UserType::AVATAR_COLORS[:P3]
                  },
                  {
                    'id' => third_wheel.id.to_s,
                    'firstName' => third_wheel.first_name,
                    'avatarColor' => Types::UserType::AVATAR_COLORS[:P1]
                  }
                ],
                'accounts' => [
                  {
                    'id' => family_account.id.to_s,
                    'mask' => family_account.mask.to_s,
                    'balances' => {
                      'totalBalance' => 234_00,
                      'totalCurrentBalance' => 234_00
                    },
                    'isVip' => false
                  }
                ],
                'avatar' => nil
              }
            ],
            'usableTeams' => [
              {
                'id' => family_account.team.id.to_s,
                'accounts' => [{ 'id' => family_account.id.to_s }],
                'avatar' => nil,
                'isVip' => false,
                'name' => family_account.team.name
              }
            ]
          }
        )
      end
    end
  end
end
