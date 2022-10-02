class AddSomeIndicesOctober2022 < ActiveRecord::Migration[6.1]
  def change
    add_index :tran_events, :check_id
    add_index :trans, :transfer_id
  end
end
