class AddIndexOnIncomingAchDatumStatus < ActiveRecord::Migration[7.0]
  def change
    add_index :incoming_ach_data, :status
  end
end
