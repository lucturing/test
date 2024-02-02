require 'rails_helper'

RSpec.describe Households::Assigner do
  let(:user) { create :user }
  let(:partner) { create :user }
  let(:team) do
    create(
      :team,
      :without_household,
      skip_adding_members_to_household: true,
      members: [user, partner]
    )
  end
  let(:subject) { described_class.new(team: team) }

  describe '#new' do
    it 'expects an account to handle assignment on' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { described_class.new(team: team) }.to_not raise_error
    end
  end

  describe '#process' do
    context 'a new team with all new owners' do
      it 'generates a new household and assigns' do
        expect { subject.process }.to change(Household, :count).by(1)
        expect(team.household).to_not eq nil
        expect(team.household.name).to eq team.name
      end

      it 'assigns all team members as household managers' do
        expect { subject.process }.to change {
            team.reload.household&.managers&.count
          }
          .from(nil)
          .to(team.members.count)
      end
    end

    context 'a new team with with several potential households' do
      let!(:first_household) do
        create(:account, owners: [user])
          .team
          .household
          .tap { |h| h.update(created_at: 2.days.ago) }
      end

      let!(:second_household) do
        create(:account, owners: [partner])
          .team
          .household
          .tap { |h| h.update(created_at: 2.days.ago) }
      end

      it 'assigns the account to the earliest household' do
        expect { subject.process }.to_not change(Household, :count)
        expect(team.reload.household).to eq first_household
      end
    end

    context 'a new team with at least 1 existing owner' do
      let!(:existing_team) do
        create(:account, skip_adding_members_to_household: true).team
      end
      let!(:user) { existing_team.members.first }

      before do
        existing_team.household.household_users.create(
          user: user,
          role: HouseholdUser::MANAGER
        )
        subject.team.reload
      end

      it 'adds the new team to the existing household and assigns' do
        expect(existing_team.household).to_not eq nil
        expect(team.household).to eq nil
        expect { subject.process }.to change(Household, :count).by(0)
        expect(team.household).to eq existing_team.household
        expect(team.household.name).to eq existing_team.name
      end

      it 'assigns all new team members to the household' do
        expect { subject.process }.to change {
            existing_team.household.reload.members.count
          }
          .from(1)
          .to(2)
      end
    end

    context 'a new team with all existing owners' do
      let!(:existing_team) { create(:account, owners: [user, partner]).team }

      it 'assigns the account to the existing pod' do
        expect(existing_team.household).to_not eq nil
        expect { subject.process }.to_not change(Household, :count)
        expect(team.household).to eq existing_team.household
        expect(team.household.name).to eq existing_team.name
      end

      it 'does not change household membership' do
        expect { subject.process }.to_not(
          change { existing_team.household.reload.members.count }.from(2)
        )
      end
    end
  end
end
