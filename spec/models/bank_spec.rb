# == Schema Information
#
# Table name: banks
#
#  id               :bigint           not null, primary key
#  city             :string
#  full_name        :string
#  name             :string
#  postal_code      :string
#  state_abbr       :string
#  street_address_1 :string
#  street_address_2 :string
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#
require 'rails_helper'

RSpec.describe Bank, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
