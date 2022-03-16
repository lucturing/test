class CreateConversationCategories < ActiveRecord::Migration[6.1]
  def change
    create_table :conversation_categories do |t|
      t.string :name, null: false
      t.bigint :conversation_id

      t.timestamps
    end
  end
end
