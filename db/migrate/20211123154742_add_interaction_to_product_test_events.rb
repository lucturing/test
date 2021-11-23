class AddInteractionToProductTestEvents < ActiveRecord::Migration[6.1]
  def change
    add_column :product_test_events, :interaction, :string
  end
end
