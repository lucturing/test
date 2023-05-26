class AddIdempoKeyToPossibleTrans < ActiveRecord::Migration[7.0]
  def change
    add_column :possible_trans, :idempotency_key, :string
  end
end
