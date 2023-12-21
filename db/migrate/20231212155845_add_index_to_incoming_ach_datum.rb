class AddIndexToIncomingAchDatum < ActiveRecord::Migration[7.0]
  def change
    add_index :incoming_ach_data, :external_id, unique: true
  end
end
