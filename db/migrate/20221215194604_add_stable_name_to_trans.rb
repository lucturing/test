class AddStableNameToTrans < ActiveRecord::Migration[6.1]
  def change
    add_column :trans, :name_is_stable, :boolean, default: false
  end
end
