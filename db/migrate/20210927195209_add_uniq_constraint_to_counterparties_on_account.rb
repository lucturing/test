class AddUniqConstraintToCounterpartiesOnAccount < ActiveRecord::Migration[6.1]
  def up
    Counterparty
      .where.not(context: 'internal')
      .where.not(account_id: nil)
      .update_all(account_id: nil)
    
    add_index :counterparties, [:account_id, :context], unique: true
  end

  def down
    remove_index :counterparties, column: [:account_id, :context]
  end
end
