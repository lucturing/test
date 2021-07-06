class AddMoreFieldsToCard < ActiveRecord::Migration[6.1]
  def change
    add_column :cards, :fulfillment_status, :string
  end
end
