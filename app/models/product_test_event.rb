# == Schema Information
#
# Table name: product_test_events
#
#  id                         :bigint           not null, primary key
#  data                       :jsonb
#  event                      :string           not null
#  interaction                :string
#  participant_type           :string
#  variant                    :string           not null
#  created_at                 :datetime         not null
#  updated_at                 :datetime         not null
#  participant_id             :bigint
#  product_test_assignment_id :bigint
#  product_test_id            :bigint           not null
#
# Indexes
#
#  index_product_test_events_on_participant                 (participant_type,participant_id)
#  index_product_test_events_on_product_test_assignment_id  (product_test_assignment_id)
#  index_product_test_events_on_product_test_id             (product_test_id)
#
class ProductTestEvent < ApplicationRecord
  belongs_to :product_test_assignment
  belongs_to :product_test
  belongs_to :participant, polymorphic: :true

  validates_presence_of :event
  validates_presence_of :variant
end
