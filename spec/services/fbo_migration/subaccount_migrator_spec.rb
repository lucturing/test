require 'rails_helper'

RSpec.describe FboMigration::SubaccountMigrator do
  let!(:user) do
    create :user, :with_partner, :with_account, team_name: 'Awesome sauce'
  end
  let(:miser) { user.accounts.miser.first }
  let(:fbo) { create(:account) }

  let(:subject) { described_class.new(from_account: miser, to_account: fbo) }

  before do
    fbo.account_ownerships.destroy_all
    Accounts::OwnerAssigner.new(account: fbo, user: user).process
  end

  describe '#subaccounts' do
    it 'returns nothing if the account has no goals' do
      expect(subject.subaccounts).to be_empty
    end

    it 'returns active goals if present' do
      goal = create(:goal, account: miser, creator: user)
      expect(subject.subaccounts.to_a).to eq [goal]
    end

    it 'doesnt return inactive goals' do
      goal =
        create(:goal, account: miser, creator: user, archived_at: Time.current)
      expect(subject.subaccounts).to be_empty
    end
  end

  describe '#process' do
    context 'no subaccounts' do
      it 'returns true if there are no goals' do
        expect(subject.process).to eq true
        expect(fbo.subaccounts.count).to eq 0
      end
    end

    context 'with subaccounts' do
      let!(:goal) { create(:goal, account: miser, creator: user) }

      before { miser.reload }

      it 'migrates the goal to the new account' do
        expect(miser.subaccounts.active.to_a).to eq [goal]
        expect(fbo.subaccounts.active.to_a).to eq []
        subject.process
        expect(miser.reload.subaccounts.active.to_a).to eq []
        expect(fbo.reload.subaccounts.active.count).to eq 1
      end
    end
  end
end
