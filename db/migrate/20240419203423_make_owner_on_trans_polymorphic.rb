class MakeOwnerOnTransPolymorphic < ActiveRecord::Migration[7.0]
  def change
    add_column :trans, :owner_type, :string
    remove_index :trans, :owner_id
    add_index :trans, [:owner_id, :owner_type]
  end
end
