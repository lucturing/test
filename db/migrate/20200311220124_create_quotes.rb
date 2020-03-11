class CreateQuotes < ActiveRecord::Migration[6.0]
  def change
    create_table :quotes do |t|
      t.string :title, null: false
      t.string :author, null: false

      t.timestamps
    end

    add_index :quotes, :title, unique: true
    Fake::Quotes.new.run
  end
end
