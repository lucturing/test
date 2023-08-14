require 'rails_helper'

RSpec.describe Households::Assigner do
  let(:team) { create(:team, :without_household) }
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
      end
    end

    context 'a new team with atleast 1 existing owner' do
      let!(:existing_team) { create(:account).team }
      let!(:user) { existing_team.members.first }

      before do
        team.team_memberships.create(user: user)
        subject.team.reload
      end

      it 'adds the new team to the existing household and assigns' do
        expect(existing_team.household).to_not eq nil
        expect(team.household).to eq nil
        expect { subject.process }.to change(Household, :count).by(0)
        expect(team.household).to eq existing_team.household
      end
    end

    context 'a new team with all existing owners' do
      let!(:existing_team) { create(:account).team }

      before do
        existing_team.members.map do |member|
          team.team_memberships.create(user: member)
        end
        subject.team.reload
      end

      it 'assigns the account to the existing pod' do
        expect(existing_team.household).to_not eq nil
        expect { subject.process }.to_not change(Household, :count)
        expect(team.household).to eq existing_team.household
      end
    end
  end
end
