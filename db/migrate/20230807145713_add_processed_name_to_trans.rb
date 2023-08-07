class AddProcessedNameToTrans < ActiveRecord::Migration[7.0]
  def change
    add_column :trans, :processed_name, :string
  end
end
