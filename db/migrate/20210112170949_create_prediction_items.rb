class CreatePredictionItems < ActiveRecord::Migration[6.0]
  def change
    create_table :prediction_items do |t|
      t.integer :source_id
      t.string :source_type
      t.integer :account_id, null: false
      t.jsonb :meta, null: false, default: {}
      t.string :status, null: false, default: 'inactive'
      t.integer :confidence_score

      t.timestamps
    end

    add_index :prediction_items, %i[source_id source_type]
    add_index :prediction_items, :account_id
    add_index :prediction_items, :status
  end
end
