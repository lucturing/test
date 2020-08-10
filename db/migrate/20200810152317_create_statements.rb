class CreateStatements < ActiveRecord::Migration[6.0]
  def change
    create_table :statements do |t|
      t.string :url, null: false
      t.integer :account_id, null: false
      t.string :scope, null: false
      t.date :date, null: false
      t.timestamps
    end

    add_index :statements, %i[account_id date scope], unique: true
  end
end
