# == Schema Information
#
# Table name: bill_infos
#
#  id                :bigint           not null, primary key
#  data              :jsonb            not null
#  shared_split_data :jsonb            not null
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  account_id        :integer          not null
#  last_editor_id    :integer
#  relationship_id   :integer
#
# Indexes
#
#  index_bill_infos_on_relationship_id  (relationship_id) UNIQUE
#
class BillInfo < ApplicationRecord
  belongs_to :relationship, optional: true
  belongs_to :last_editor, class_name: 'User', optional: true
  belongs_to :account

  before_save :ensure_data_is_valid
  before_save :ensure_shared_split_is_valid

  INITIAL_STATE = [
    { 'name' => 'Rent/Mortgage', 'amountInCents' => 0 },
    { 'name' => 'Credit Card', 'amountInCents' => 0 },
    { 'name' => 'Utilities', 'amountInCents' => 0 },
    { 'name' => 'Everything Else', 'amountInCents' => 0 }
  ].freeze

  def ensure_data_is_valid
    self.data = INITIAL_STATE unless data && data.length > 0
  end

  def ensure_shared_split_is_valid
    user_ids = AccountOwnership.where(account: account).pluck(:user_id) # get fresh data
    included_user_ids = []
    included_percents = []
    (shared_split_data || []).map do |segment|
      included_user_ids << segment['userId'].to_i
      included_percents << segment['percentage'].to_i
    end

    includes_all_users =
      included_user_ids.present? && included_user_ids == user_ids ||
        included_user_ids == user_ids.reverse
    valid_amounts =
      included_percents == [100, 100] || included_percents.sum == 100

    return true if includes_all_users && valid_amounts
    corrected_data = []
    if included_user_ids.empty?
      user_ids.map do |user_id|
        corrected_data << { userId: user_id, percentage: 50 }
      end
    elsif includes_all_users && !valid_amounts
      first_user_id = shared_split_data[0]['userId'].to_i
      first_perc = shared_split_data[0]['percentage'].to_i
      if shared_split_data[1]
        second_user_id = shared_split_data[1]['userId'].to_i
        second_perc = first_perc == 100 ? 100 : 100 - first_perc
        corrected_data = [
          { userId: first_user_id, percentage: first_perc },
          { userId: second_user_id, percentage: second_perc }
        ]
      else
        corrected_data = [{ userId: first_user_id, percentage: 100 }]
      end
    elsif !includes_all_users
      user_ids.map do |user_id|
        corrected_data << { userId: user_id, percentage: 50 }
      end
    end
    self.shared_split_data = corrected_data
  end
end
