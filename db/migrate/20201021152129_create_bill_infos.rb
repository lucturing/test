class CreateBillInfos < ActiveRecord::Migration[6.0]
  def change
    create_table :bill_infos do |t|
      t.jsonb :data, null: false, default: {}
      t.integer :relationship_id, null: false
      t.integer :last_editor_id

      t.timestamps
    end

    add_index :bill_infos, :relationship_id, unique: true
  end
end
