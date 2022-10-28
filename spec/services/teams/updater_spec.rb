require 'rails_helper'

RSpec.describe Teams::Updater do
  describe '#update' do
    let(:user) { create :user, :with_partner, :with_account }
    let(:existing_account) { user.accounts.first }
    let!(:team) do
      create :team,
             creator: user,
             members: existing_account.users,
             accounts: [existing_account]
    end

    let(:new_account) { create :account }
    let(:new_user) { create :user }

    subject do
      described_class.new(
        team,
        accounts: [new_account],
        members: [new_user],
        name: 'Alpaca Backpackers'
      )
    end

    it 'updates the team name' do
      subject.update
      expect(subject.result.name).to eq 'Alpaca Backpackers'
    end

    it 'is true with no errors' do
      expect(subject.update).to be true
      expect(subject.errors).to be_empty
    end

    it 'adds users as team members' do
      subject.update
      expect(subject.result.members).to contain_exactly(
        *existing_account.users,
        new_user
      )
    end

    it 'adds accounts to team' do
      subject.update
      expect(subject.result.accounts).to contain_exactly(
        existing_account,
        new_account
      )
    end

    context 're-adding users or accounts' do
      subject do
        described_class.new(team, accounts: [existing_account], members: [user])
      end

      it 'does not re-add users' do
        expect { subject.update }.to_not(change { team.reload.member_ids })
      end

      it 'does not re-add accounts' do
        expect { subject.update }.to_not(change { team.reload.account_ids })
      end
    end

    context 'attempting to add another teams account' do
      let!(:other_team) { create :team, creator: user, accounts: [new_account] }

      it 'makes no updates' do
        expect { subject.update }.to_not(
          change { [team.reload.name, team.member_ids, team.account_ids] }
        )
      end

      it 'is false & populates errors' do
        expect(subject.update).to be false
        expect(subject.errors).to eq [
             { accounts: 'cannot belong to multiple teams' }
           ]
      end
    end
  end
end
