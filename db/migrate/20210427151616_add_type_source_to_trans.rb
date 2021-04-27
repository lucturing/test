class AddTypeSourceToTrans < ActiveRecord::Migration[6.1]
  def change
    add_column :trans, :type_source, :string
    add_index :trans, :type_source
  end
end
