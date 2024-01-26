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
require 'rails_helper'

RSpec.describe HouseholdUser, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
