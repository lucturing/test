class FixTempIdColtype < ActiveRecord::Migration[6.1]
  def change
    change_column :trans, :temp_card_id, :string
  end
end
