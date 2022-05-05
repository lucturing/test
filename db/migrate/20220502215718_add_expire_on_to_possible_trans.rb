class AddExpireOnToPossibleTrans < ActiveRecord::Migration[6.1]
  def change
    add_column :possible_trans, :expire_on, :date
    add_index :possible_trans, [:expire_on, :expired_at]
  end
end
