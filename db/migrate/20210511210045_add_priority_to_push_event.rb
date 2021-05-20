class AddPriorityToPushEvent < ActiveRecord::Migration[6.1]
  def change
    add_column :push_events, :priority, :string, default: 'default'
  end
end
