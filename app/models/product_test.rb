# == Schema Information
#
# Table name: product_tests
#
#  id                :bigint           not null, primary key
#  assignment_method :string
#  description       :string
#  ends_on           :date
#  name              :string
#  starts_on         :date
#  variants          :text             default([]), is an Array
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#
class ProductTest < ApplicationRecord
  enum assignment_method: { even_odd: 'even_odd' }
  validate :variant_count_is_valid

  has_many :product_test_assignments
  has_many :participants, through: :product_test_assignments
  has_many :product_test_events, through: :product_test_assignments

  private

  def variant_count_is_valid
    if even_odd? && variants.count != 2
      errors.add(:variants, 'must have exactly 2 values for even_odd rule')
    end
  end
end
