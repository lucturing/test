class CreateRiskData < ActiveRecord::Migration[6.1]
  def change
    create_table :risk_data do |t|
      t.integer :source_id, null: false
      t.string :source_type, null: false
      t.jsonb :result, null: false, default: {}
      t.string :system, null: false

      t.timestamps
    end
    add_index :risk_data, [:source_id, :source_type]
  end
end
