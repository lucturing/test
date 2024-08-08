class AddIndexToTransOnIncomingAchDatumId < ActiveRecord::Migration[7.0]
  def change
    add_index :trans, :incoming_ach_datum_id
  end
end
