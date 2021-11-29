class UpdateProductTestEvents < ActiveRecord::Migration[6.1]
  def change
    add_reference :product_test_events, :participant, polymorphic: true, index: true
  end
end
