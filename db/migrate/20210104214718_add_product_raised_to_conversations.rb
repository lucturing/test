class AddProductRaisedToConversations < ActiveRecord::Migration[6.0]
  def change
    add_column :conversations, :product_raised, :boolean
  end
end
