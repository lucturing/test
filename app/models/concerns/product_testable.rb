module ProductTestable
  extend ActiveSupport::Concern

  included do
    has_many :product_test_assignments, as: :participant
    has_many :product_tests, through: :product_test_assignments

    def active_product_tests
      product_tests.where(
        '(starts_on >= ? AND ends_on IS NULL) OR ends_on <= ?',
        Date.current,
        Date.current
      )
    end

    private
  end
end
