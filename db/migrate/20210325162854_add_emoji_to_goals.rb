class AddEmojiToGoals < ActiveRecord::Migration[6.0]
  def change
    add_column :goals, :emoji, :string
  end
end
