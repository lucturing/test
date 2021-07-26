require 'rails_helper'

RSpec.describe Team, type: :model do
  it 'sets a default team name when none is provided' do
    new_team = described_class.new(name: nil, creator: create(:user))
    expect(new_team).to be_valid
    expect(new_team.name).to eq ' '
    expect(new_team.save).to be true
  end

  it 'sets a default team name when none is provided & creator has one' do
    new_team =
      described_class.new(
        name: nil,
        creator: create(:user, team_name: 'whatever')
      )
    expect(new_team).to be_valid
    expect(new_team.name).to eq 'whatever'
    expect(new_team.save).to be true
  end
end
