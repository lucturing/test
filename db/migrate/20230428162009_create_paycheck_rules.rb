class CreatePaycheckRules < ActiveRecord::Migration[6.1]
  def change
    create_table :paycheck_rules do |t|
      t.references :paycheck, null: false, foreign_key: true
      t.string :paycheck_cycle, null: false
      t.jsonb :disbursements, null: false, default: []
      t.datetime :deleted_at

      t.timestamps
    end
  end
end
