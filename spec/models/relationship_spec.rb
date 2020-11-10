# == Schema Information
#
# Table name: relationships
#
#  id                :bigint           not null, primary key
#  active            :boolean          default(TRUE)
#  relationship_type :string
#  team_name         :string
#  user_ids          :text             default([]), is an Array
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  creator_id        :integer          not null
#
# Indexes
#
#  index_relationships_on_active      (active)
#  index_relationships_on_creator_id  (creator_id)
#  index_relationships_on_user_ids    (user_ids) USING gin
#

require 'rails_helper'

RSpec.describe Relationship, type: :model do
  let!(:user) { create(:user) }
  let!(:partner) { create(:user) }

  describe '.create_couple' do
    it 'creates a relationship with expected parameters' do
      Timecop.freeze do
        r =
          Relationship.create_couple(
            user: user, partner: partner, status: 'something'
          )
        expect(r.user_ids).to match_array([user.id, partner.id].map(&:to_s))
        expect(r.primary_user).to eq user
        expect(r.active_at.to_i).to eq Time.now.utc.to_i
        expect(r.status).to eq 'something'
      end
    end
  end

  describe '#users' do
    let(:relationship) do
      Relationship.create(user_ids: [user.id, partner.id], primary_user: user)
    end

    it 'returns the users in the relationship' do
      expect(relationship.users).to match_array([user, partner])
    end
  end

  describe '#generate_bill_info_initial_state' do
    let(:relationship) do
      Relationship.new(user_ids: [user.id, partner.id], primary_user: user)
    end

    it 'is called on create' do
      expect(relationship.persisted?).to eq false
      expect(relationship).to receive(:generate_bill_info_initial_state)
      relationship.save
    end

    it 'creates the correct bill info object with expected attributes' do
      relationship.save
      expect(relationship.bill_info).to_not eq nil
      expect(relationship.bill_info.data).to eq BillInfo::INITIAL_STATE
    end
  end
end
