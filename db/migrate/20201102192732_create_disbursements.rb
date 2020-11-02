class CreateDisbursements < ActiveRecord::Migration[6.0]
  def change
    create_table :disbursements do |t|
      t.integer :creator_id, null: false
      t.jsonb :effects, null: false, default: {}
      t.integer :source_id
      t.string :source_type
      t.datetime :processed_at

      t.timestamps
    end

    add_index :disbursements, :creator_id
    add_index :disbursements, %i[source_id source_type]
    add_index :disbursements, :processed_at
  end
end
