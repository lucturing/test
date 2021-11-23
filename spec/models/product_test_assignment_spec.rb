# == Schema Information
#
# Table name: product_test_assignments
#
#  id               :bigint           not null, primary key
#  participant_type :string           not null
#  variant          :string           not null
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  participant_id   :bigint           not null
#  product_test_id  :bigint           not null
#
# Indexes
#
#  index_product_test_assignments_on_participant           (participant_type,participant_id)
#  index_product_test_assignments_on_participant_and_test  (product_test_id,participant_type,participant_id) UNIQUE
#  index_product_test_assignments_on_product_test_id       (product_test_id)
#
require 'rails_helper'

RSpec.describe ProductTestAssignment, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
