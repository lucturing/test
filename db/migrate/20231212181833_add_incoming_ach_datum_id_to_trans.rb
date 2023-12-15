class AddIncomingAchDatumIdToTrans < ActiveRecord::Migration[7.0]
  def change
    add_column :trans, :incoming_ach_datum_id, :integer
  end
end
