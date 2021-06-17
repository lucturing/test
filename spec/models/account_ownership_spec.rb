# == Schema Information
#
# Table name: account_ownerships
#
#  id          :bigint           not null, primary key
#  role        :string           default("owner")
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  account_id  :integer          not null
#  tp_owner_id :string
#  user_id     :integer          not null
#
# Indexes
#
#  index_account_ownerships_on_tp_owner_id             (tp_owner_id)
#  index_account_ownerships_on_user_id_and_account_id  (user_id,account_id) UNIQUE
#

require 'rails_helper'

RSpec.describe AccountOwnership, type: :model do
  it { should belong_to(:user) }
  it { should belong_to(:account) }

  describe 'role' do
    let(:ao) do
      build :account_ownership, user: create(:user), account: create(:account)
    end
    it 'defaults to "owner"' do
      expect(ao.role).to eq 'owner'
    end
  end

  describe 'team sync' do
    let(:account) { create :account }
    let(:ao) { build :account_ownership, user: user, account: account }

    context 'team does not yet exist' do
      let(:user) { create(:user, team_name: 'Pandas') }

      it 'creates a team for these users' do
        expect { ao.save! }.to(
          change { [user.reload.teams.count, account.reload.team] }
        )
      end
    end

    context 'team already exists' do
      let!(:user) { create(:user, :with_partner) }
      let!(:team) do
        create(
          :team,
          name: 'Meow', members: [user.partner], creator: user.partner
        )
      end

      it 'updates the team for these users' do
        expect { ao.save! }.to(
          change { team.reload.member_ids }.from([user.partner.id]).to(
            [user.id, user.partner.id]
          )
        )
      end
    end
  end
end
