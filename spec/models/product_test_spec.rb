# == Schema Information
#
# Table name: product_tests
#
#  id                :bigint           not null, primary key
#  assignment_method :string
#  description       :string
#  ends_on           :date
#  name              :string
#  scope             :string           not null
#  starts_on         :date
#  variants          :text             default([]), is an Array
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#
# Indexes
#
#  index_product_tests_on_name  (name) UNIQUE
#
require 'rails_helper'

RSpec.describe ProductTest, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
