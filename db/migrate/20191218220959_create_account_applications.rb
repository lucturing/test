class CreateAccountApplications < ActiveRecord::Migration[6.0]
  def change
    enable_extension 'uuid-ossp'
    enable_extension 'pgcrypto'
    create_table :account_applications do |t|
      t.integer :user_id, null: false
      t.string :status, null: false, default: 'pending'
      t.uuid :external_id, default: -> { "uuid_generate_v4()" }, null: false
      t.timestamps
    end

    add_index :account_applications, :user_id
    add_index :account_applications, :status
  end
end
