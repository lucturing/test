module ProductTestable
  extend ActiveSupport::Concern

  included do
    has_many :product_test_assignments, as: :participant
    has_many :product_tests, through: :product_test_assignments

    def product_test_participant?(test_name:, variant:)
      active_product_test_assignments
        .joins(:product_test)
        .exists?(product_test: { name: test_name }, variant: variant)
    end

    def active_product_test_assignments
      product_test_assignments.joins(:product_test).merge(ProductTest.active)
    end
  end
end
