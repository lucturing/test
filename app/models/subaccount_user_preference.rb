# == Schema Information
#
# Table name: subaccount_user_preferences
#
#  id            :bigint           not null, primary key
#  position      :integer          default(0), not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  subaccount_id :integer          not null
#  user_id       :integer          not null
#
# Indexes
#
#  index_subaccount_user_preferences_on_subaccount_id_and_position  (subaccount_id,position)
#  index_subaccount_user_preferences_on_subaccount_id_and_user_id   (subaccount_id,user_id) UNIQUE
#
class SubaccountUserPreference < ApplicationRecord
  belongs_to :subaccount
  belongs_to :user

  validates_presence_of :subaccount_id, :user_id, :position
end
