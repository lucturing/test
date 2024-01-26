# == Schema Information
#
# Table name: households
#
#  id         :bigint           not null, primary key
#  name       :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
require 'rails_helper'

RSpec.describe Household, type: :model do
  it { should have_many(:teams) }
  it { should have_many(:accounts).through(:teams) }
  it { should have_many(:team_members).through(:teams).source(:members) }
  it { should have_many(:subscriptions) }
  it { should have_many(:household_users) }
  it { should have_many(:members).through(:household_users).source(:user) }
  it { should have_many(:managers).through(:household_users).source(:user) }

  describe '#max_member_count' do
    let_it_be(:household) { create(:household) }
    let_it_be(:subscription_plan) do
      create(:subscription_plan, member_limit: 10)
    end

    context 'when household has no active subscriptions' do
      it 'returns the default max member count' do
        expect(household.max_member_count).to eq(Household::DEFAULT_MAX_MEMBERS)
      end
    end

    context 'when household has active subscriptions' do
      let!(:subscription) do
        create(
          :subscription,
          status: 'active',
          subscriber: household,
          subscription_plan: subscription_plan
        )
      end
      it 'returns the max member count from the active subscription' do
        expect(household.max_member_count).to eq(10)
      end
    end
  end

  describe '#assign_roles_to_team_members' do
    let_it_be(:user) { create(:user) }
    let_it_be(:partner) { create(:user) }
    let_it_be(:other_user) { create(:user) }
    let!(:household) do
      create(:household, skip_adding_members_to_household: true, teams: teams)
    end
    let!(:teams) do
      [
        create(:account, owners: [user, partner]).team,
        create(:account, owners: [other_user]).team
      ]
    end

    context 'when household has no members' do
      it 'assigns the earliest team members as managers' do
        expect { household.assign_roles_to_team_members }.to(
          change do
              [household.reload.managers.count, household.reload.members.count]
            end
            .from([0, 0])
            .to([2, 3])
        )
      end
    end

    context 'when household has some, but not all team members assigned roles' do
      let!(:household_users) do
        [
          create(:household_user, user: user, household: household),
          create(:household_user, user: partner, household: household)
        ]
      end

      it 'assigns any outstanding users to roles' do
        expect { household.assign_roles_to_team_members }.to(
          change do
              [household.reload.managers.count, household.reload.members.count]
            end
            .from([0, 2])
            .to([2, 3])
        )
      end
    end

    context 'when household already has managers' do
      let!(:household_users) do
        [
          create(
            :household_user,
            user: user,
            household: household,
            role: 'manager'
          ),
          create(:household_user, user: partner, household: household)
        ]
      end

      it 'assigns any outstanding users to roles without assigning new managers' do
        expect { household.assign_roles_to_team_members }.to(
          change do
              [household.reload.managers.count, household.reload.members.count]
            end
            .from([1, 2])
            .to([1, 3])
        )
      end
    end

    context 'when team_member_ids and member_ids are the same' do
      let!(:household_users) do
        [
          create(:household_user, user: user, household: household),
          create(:household_user, user: partner, household: household),
          create(:household_user, user: other_user, household: household)
        ]
      end

      it 'does nothing' do
        expect { household.assign_roles_to_team_members }.not_to(
          change { HouseholdUser.count }
        )
      end
    end
  end
end
