class CreatePaydayInstances < ActiveRecord::Migration[6.1]
  def change
    create_table :payday_instances do |t|
      t.references :paycheck, null: false, foreign_key: true
      t.references :paycheck_rule, null: false, foreign_key: true
      t.date :process_on
      t.datetime :processed_at
      t.string :status, null: false, default: 'pending'
      t.jsonb :disbursements, null: false, default: []
      t.jsonb :results, null: false, default: []

      t.timestamps
    end
  end
end
