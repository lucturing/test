class AddDeleterToPaycheckRules < ActiveRecord::Migration[6.1]
  def change
    add_column :paychecks, :deleter_id, :integer
    add_column :paychecks, :deleter_type, :string
    add_column :paycheck_rules, :deleter_id, :integer
    add_column :paycheck_rules, :deleter_type, :string

    add_index :paychecks, :deleted_at
  end
end
