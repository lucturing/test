class CreateUsers < ActiveRecord::Migration[6.0]
  def change
    create_table :users do |t|
      t.integer :pfm_user_id, null: false

      t.timestamps
    end

    add_index :users, :pfm_user_id
  end
end
