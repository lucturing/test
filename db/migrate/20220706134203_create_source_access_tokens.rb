class CreateSourceAccessTokens < ActiveRecord::Migration[6.1]
  def change
    create_table :source_access_tokens do |t|
      t.string :token, null: false
      t.string :client_id, null: false
      t.datetime :added_at

      t.timestamps
    end

    add_index :source_access_tokens, :token, unique: true
  end
end
