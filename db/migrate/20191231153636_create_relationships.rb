class CreateRelationships < ActiveRecord::Migration[6.0]
  def change
    create_table :relationships do |t|
      t.text :user_ids, array: true, default: []
      t.datetime :active_at
      t.datetime :ended_at
      t.integer :primary_user_id

      t.timestamps
    end

    add_index :relationships, :user_ids, unique: true
  end
end
