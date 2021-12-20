class AddTpIssuedCheckIdToTrans < ActiveRecord::Migration[6.1]
  def change
    add_column :trans, :tp_issued_check_id, :string
  end
end
