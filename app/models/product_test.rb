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
class ProductTest < ApplicationRecord
  ASSIGNERS = {
    'even_odd' => ProductTests::Assigners::EvenOdd,
    'multivariant' => ProductTests::Assigners::Multivariant
  }

  enum assignment_method: { even_odd: 'even_odd', multivariant: 'multivariant' }
  enum scope: { account: 'account', user: 'user' }
  before_save :ensure_variants_unique_in_list
  validate :variant_count_is_valid

  has_many :product_test_assignments
  has_many :account_participants,
           through: :product_test_assignments,
           source_type: 'Account'
  has_many :product_test_events, through: :product_test_assignments

  scope :active,
        -> {
          where(
            'starts_on <= ? AND (ends_on IS NULL OR ends_on >= ?)',
            Date.current,
            Date.current
          )
        }

  def assigner
    ASSIGNERS[assignment_method]
  end

  private

  def ensure_variants_unique_in_list
    variants = variants&.uniq
  end

  def variant_count_is_valid
    if even_odd? && variants&.uniq&.count != 2
      errors.add(
        :variants,
        'must have exactly 2 unique values for even_odd rule'
      )
    elsif multivariant? && variants&.uniq&.count < 2
      errors.add(
        :variants,
        'must have at least 2 unique values for multivariant rule'
      )
    end
  end
end
