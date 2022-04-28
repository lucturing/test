class StoreTempCardIdOnTx < ActiveRecord::Migration[6.1]
  def change
    add_column :trans, :temp_card_id, :integer
  end
end
