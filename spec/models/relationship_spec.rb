# == Schema Information
#
# Table name: relationships
#
#  id              :bigint           not null, primary key
#  active_at       :datetime
#  ended_at        :datetime
#  status          :string
#  user_ids        :text             default([]), is an Array
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  primary_user_id :integer
#
# Indexes
#
#  index_relationships_on_user_ids  (user_ids) UNIQUE
#

require 'rails_helper'

RSpec.describe Relationship, type: :model do
  let!(:user) { create(:user) }
  let!(:partner) { create(:user) }

  describe '.create_couple' do
    it 'creates a relationship with expected parameters' do
      Timecop.freeze do
        r =
          described_class.create_couple(
            user: user, partner: partner, status: 'something'
          )
        expect(r.user_ids).to match_array([user.id, partner.id].map(&:to_s))
        expect(r.primary_user).to eq user
        expect(r.active_at.to_i).to eq Time.now.utc.to_i
        expect(r.status).to eq 'something'
      end
    end

    context 'team does not yet exist' do
      let!(:user) { create(:user, team_name: 'Pandas') }

      it 'creates a team for these users' do
        expect do
          described_class.create_couple(
            user: user, partner: partner, status: 'something'
          )
        end.to(change { [user.reload.teams.count, partner.reload.teams.count] })
      end
    end

    context 'team already exists' do
      let!(:user) { create(:user) }
      let!(:team) { create(:team, name: 'hi', members: [user], creator: user) }

      it 'updates the team for these users' do
        expect do
          described_class.create_couple(
            user: user, partner: partner, status: 'something'
          )
        end.to(
          change { team.reload.member_ids }.from([user.id]).to(
            [user.id, partner.id]
          )
        )
      end
    end
  end

  describe '#users' do
    let(:relationship) do
      described_class.create(
        user_ids: [user.id, partner.id], primary_user: user
      )
    end

    it 'returns the users in the relationship' do
      expect(relationship.users).to match_array([user, partner])
    end
  end
end
