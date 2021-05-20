class CreateRules < ActiveRecord::Migration[6.1]
  def change
    create_table :rules do |t|
      t.text :account_ids, array: true, default: []
      t.integer :creator_id, null: false
      t.integer :source_id
      t.string :source_type
      t.datetime :deactivated_at
      t.string :name_criteria, null: false
      t.string :name_match_type, null: false, default: 'regexp'
      t.string :rule_type, null: false
      t.jsonb :effect, null: false, default: {}

      t.timestamps
    end

    add_index :rules, :account_ids, using: :gin
    add_index :rules, :creator_id
    add_index :rules, %i[source_type source_id]
    add_index :rules, :deactivated_at
    add_index :rules, :rule_type
  end
end
