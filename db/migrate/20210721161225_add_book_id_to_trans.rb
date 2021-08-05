class AddBookIdToTrans < ActiveRecord::Migration[6.1]
  def change
    add_column :trans, :tp_book_id, :string
    add_index :trans, :tp_book_id
  end
end
