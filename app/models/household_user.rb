# == Schema Information
#
# Table name: household_users
#
#  id           :bigint           not null, primary key
#  role         :string           default("member"), not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  household_id :bigint           not null
#  user_id      :bigint           not null
#
# Indexes
#
#  index_household_users_on_household_id                       (household_id)
#  index_household_users_on_user_id                            (user_id)
#  index_household_users_on_user_id_and_household_id           (user_id,household_id) UNIQUE
#  index_household_users_on_user_id_and_household_id_and_role  (user_id,household_id,role)
#
class HouseholdUser < ApplicationRecord
  MANAGER = 'manager'.freeze
  MEMBER = 'member'.freeze
  enum role: { manager: MANAGER, member: MEMBER }

  belongs_to :user
  belongs_to :household
end
