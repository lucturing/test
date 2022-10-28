require 'rails_helper'

RSpec.describe Teams::Creator do
  describe '#create' do
    let(:account) { create :account, :without_team }
    let(:user) { account.users.first }
    subject do
      described_class.new(
        accounts: [account],
        members: account.users,
        creator: user,
        name: 'Team nifty'
      )
    end

    it 'creates a new team' do
      expect { subject.create }.to(change { Team.count }.by(1))
      expect(subject.result.name).to eq 'Team nifty'
    end

    it 'is true with no errors' do
      expect(subject.create).to be true
      expect(subject.errors).to be_empty
    end

    it 'adds users as team members' do
      subject.create
      expect(subject.result.members).to contain_exactly(*account.users)
    end

    it 'adds default team IDs to users if blank' do
      subject.create
      expect(subject.result.members.map(&:preferences)).to contain_exactly(
        { 'defaultTeamId' => subject.result.id },
        { 'defaultTeamId' => subject.result.id }
      )
    end

    it 'does not add default team IDs to users if existing' do
      user.update!(preferences: { 'defaultTeamId' => 100 })
      subject.create
      expect(subject.result.members.map(&:preferences)).to contain_exactly(
        { 'defaultTeamId' => 100 },
        { 'defaultTeamId' => subject.result.id }
      )
    end

    it 'adds accounts to team' do
      subject.create
      expect(subject.result.accounts).to contain_exactly(account)
    end

    context 'when team name is blank' do
      it 'populates a reasonable default' do
        creator =
          described_class.new(
            accounts: [account],
            members: account.users,
            creator: user,
            name: nil
          )

        creator.create
        expect(creator.result.name).to eq account
             .users
             .map(&:last_name)
             .join(' ')
      end
    end

    context 'when provided an account thats already in a team' do
      let!(:team) { create :team, accounts: [account], creator: create(:user) }

      it 'does not create a new team' do
        expect { subject.create }.to_not(change { Team.count })
      end

      it 'populates errors' do
        expect(subject.create).to be false
        expect(subject.errors.as_json).to eq(
          [{ 'accounts' => 'cannot belong to multiple teams' }]
        )
      end

      it 'does not make changes to existing team' do
        expect { subject.create }.to_not(change { team.reload.attributes })
      end
    end

    context 'with members who are already in a team' do
      let!(:team) do
        create :team,
               accounts: create_list(:account, 2),
               creator: create(:user),
               members: account.users
      end

      it 'creates a new team' do
        expect { subject.create }.to(change { Team.count }.by(1))
        expect(subject.result.name).to eq 'Team nifty'
        expect(subject.result.members).to contain_exactly(*account.users)
        expect(subject.result.accounts).to contain_exactly(account)
      end
    end
  end
end
