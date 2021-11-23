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
class ProductTestAssignment < ApplicationRecord
  delegate :name, :scope, :starts_on, :ends_on, to: :product_test
  belongs_to :product_test
  belongs_to :participant, polymorphic: true
  has_many :product_test_events

  validates_uniqueness_of :product_test_id,
                          scope: %i[participant_id participant_type]
end
