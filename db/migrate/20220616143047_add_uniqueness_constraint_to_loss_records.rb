class AddUniquenessConstraintToLossRecords < ActiveRecord::Migration[6.1]
  def change
    add_index :loss_records, [:category, :account_id], unique: true
  end
end
