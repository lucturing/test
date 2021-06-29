class CreateTransactionRules < ActiveRecord::Migration[6.1]
  def up
    create_table :transaction_rules do |t|
      t.references :rule
      t.references :tran
      t.datetime :deleted_at
      t.timestamps null: false
    end

    add_index :transaction_rules, %i[rule_id tran_id], unique: true
    add_index :transaction_rules, :deleted_at

    Tran.where('array_length(applied_rule_ids, 1) > 0').find_each do |tx|
      rules = Rule.where(id: tx.applied_rule_ids).active
      tx.update!(rules: rules)
    end

    remove_column :trans, :applied_rule_ids
  end

  def down
    add_column :trans,
               :applied_rule_ids,
               :text,
               array: true, null: false, default: []
    add_index :trans, :applied_rule_ids, using: :gin

    TransactionRule.includes(:tx, :rule).find_each do |tx_rule|
      tx_rule.tx.update(applied_rule_ids: tx_rule.applied_rules.map(&:id))
    end

    drop_table :transaction_rules
  end
end
