class CreateDataSharingOptIns < ActiveRecord::Migration[6.1]
  def change
    create_table :data_sharing_opt_ins do |t|
      t.jsonb :integration_metadata, default: {}, null: false
      t.datetime :last_update_at
      t.datetime :opted_in_at
      t.datetime :opted_out_at
      t.string :partner
      t.string :external_id
      t.references :user

      t.timestamps
    end

    add_index :data_sharing_opt_ins, [:user_id, :partner], unique: true
  end
end
