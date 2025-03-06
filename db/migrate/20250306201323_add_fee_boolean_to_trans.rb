class AddFeeBooleanToTrans < ActiveRecord::Migration[7.0]
  def change
    add_column :trans, :fee, :boolean, null: false, default: false
  end
end
