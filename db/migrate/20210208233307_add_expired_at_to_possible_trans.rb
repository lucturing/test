class AddExpiredAtToPossibleTrans < ActiveRecord::Migration[6.0]
  def change
    add_column :possible_trans, :expired_at, :datetime
    add_index :possible_trans, :expired_at
  end
end
