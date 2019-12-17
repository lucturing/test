# == Schema Information
#
# Table name: profiles
#
#  id                       :bigint           not null, primary key
#  city                     :string
#  date_of_birth            :date
#  individual_annual_income :string
#  occupation               :string
#  pay_frequency            :string
#  source_of_income         :string
#  ssn                      :binary
#  ssn_iv                   :binary
#  ssn_key                  :binary
#  state                    :string
#  street_address_1         :string
#  street_address_2         :string
#  zipcode                  :string
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  user_id                  :integer          not null
#
# Indexes
#
#  index_profiles_on_user_id  (user_id) UNIQUE
#

require 'rails_helper'

RSpec.describe Profile, type: :model do
  it { should validate_presence_of(:user_id) }
end
