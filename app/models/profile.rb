# == Schema Information
#
# Table name: profiles
#
#  id               :bigint           not null, primary key
#  city             :string
#  date_of_birth    :date
#  state            :string
#  street_address_1 :string
#  street_address_2 :string
#  zipcode          :string
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  user_id          :integer          not null
#
# Indexes
#
#  index_profiles_on_user_id  (user_id) UNIQUE
#

class Profile < ApplicationRecord
  belongs_to :user

  validates_presence_of :user_id
end
