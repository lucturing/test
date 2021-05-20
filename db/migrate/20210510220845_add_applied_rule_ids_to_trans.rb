class AddAppliedRuleIdsToTrans < ActiveRecord::Migration[6.1]
  def change
    add_column :trans,
               :applied_rule_ids,
               :text,
               array: true, null: false, default: []
    add_index :trans, :applied_rule_ids, using: :gin
  end
end
