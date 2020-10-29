# == Schema Information
#
# Table name: bill_infos
#
#  id                :bigint           not null, primary key
#  data              :jsonb            not null
#  shared_split_data :jsonb            not null
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  last_editor_id    :integer
#  relationship_id   :integer          not null
#
# Indexes
#
#  index_bill_infos_on_relationship_id  (relationship_id) UNIQUE
#
require 'rails_helper'

RSpec.describe BillInfo, type: :model do
  let(:user) { create(:user) }
  let(:relationship) do
    Relationship.create(
      user_ids: [user.id, create(:user).id], primary_user: user
    )
  end
  let(:subject) { described_class.new(relationship_id: relationship.id) }

  before do
    allow_any_instance_of(Relationship).to receive(
      :generate_bill_info_initial_state
    ).and_return true
  end

  describe 'INITIAL_STATE' do
    it 'has the expected value' do
      expect(BillInfo::INITIAL_STATE).to eq(
        [
          { 'name' => 'Rent/Mortgage', 'amountInCents' => 0 },
          { 'name' => 'Credit Card', 'amountInCents' => 0 },
          { 'name' => 'Utilities', 'amountInCents' => 0 },
          { 'name' => 'Everything Else', 'amountInCents' => 0 }
        ]
      )
    end
  end

  describe '#ensure_data_is_valid' do
    it 'is called on initial creation' do
      expect(subject).to receive(:ensure_data_is_valid)
      subject.save
    end

    it 'doesnt modify data if its already something valid' do
      subject.data = { 'foo' => 'bar' }
      expect(subject).to receive(:ensure_data_is_valid).and_call_original
      expect { subject.save }.to_not change(subject, :data)
    end

    it 'resets initial state if data is nullified' do
      subject.data = nil
      expect { subject.save }.to change(subject, :data)
      expect(subject.data).to eq BillInfo::INITIAL_STATE
    end

    it 'resets initial state if data is empty' do
      subject.data = {}
      expect { subject.save }.to change(subject, :data)
      expect(subject.data).to eq BillInfo::INITIAL_STATE
    end
  end

  describe '#ensure_shared_split_is_valid' do
    it 'is called on initial creation' do
      expect(subject).to receive(:ensure_shared_split_is_valid)
      subject.save
    end

    it 'sets the default initial state if nil' do
      subject.shared_split_data = nil
      subject.save
      expect(subject.shared_split_data).to eq [
           { 'userId' => relationship.user_ids.first.to_i, 'percentage' => 50 },
           { 'userId' => relationship.user_ids.last.to_i, 'percentage' => 50 }
         ]
    end

    it 'doesnt change the value if the current is valid non-full' do
      new_state = [
        { 'userId' => relationship.user_ids.first.to_i, 'percentage' => 60 },
        { 'userId' => relationship.user_ids.last.to_i, 'percentage' => 40 }
      ]
      subject.shared_split_data = new_state
      subject.save
      expect(subject.shared_split_data).to eq new_state
    end

    it 'doesnt change the value if the current is valid full amounts' do
      new_state = [
        { 'userId' => relationship.user_ids.first.to_i, 'percentage' => 100 },
        { 'userId' => relationship.user_ids.last.to_i, 'percentage' => 100 }
      ]
      subject.shared_split_data = new_state
      subject.save
      expect(subject.shared_split_data).to eq new_state
    end

    it 'corrects incorrect values' do
      bad_state = [
        { 'userId' => relationship.user_ids.first.to_i, 'percentage' => 70 },
        { 'userId' => relationship.user_ids.last.to_i, 'percentage' => 50 }
      ]
      subject.shared_split_data = bad_state
      subject.save
      expect(subject.shared_split_data).to eq [
           { 'userId' => relationship.user_ids.first.to_i, 'percentage' => 70 },
           { 'userId' => relationship.user_ids.last.to_i, 'percentage' => 30 }
         ]
    end

    it 'corrects missing user data' do
      bad_state = [
        { 'userId' => relationship.user_ids.first.to_i, 'percentage' => 70 }
      ]
      subject.shared_split_data = bad_state
      subject.save
      expect(subject.shared_split_data).to eq [
           { 'userId' => relationship.user_ids.first.to_i, 'percentage' => 50 },
           { 'userId' => relationship.user_ids.last.to_i, 'percentage' => 50 }
         ]
    end
  end
end
