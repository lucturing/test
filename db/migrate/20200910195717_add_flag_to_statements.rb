class AddFlagToStatements < ActiveRecord::Migration[6.0]
  def change
    add_column :statements, :processed_notifications_at, :datetime
  end
end
