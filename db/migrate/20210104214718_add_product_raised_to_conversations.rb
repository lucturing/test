class AddProductRaisedToConversations < ActiveRecord::Migration[6.0]
  def change
    add_column :conversations,
               :product_raised,
               :boolean,
               null: false, default: false
    add_index :conversations, :product_raised
  end
end
