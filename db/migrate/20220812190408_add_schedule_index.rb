class AddScheduleIndex < ActiveRecord::Migration[6.1]
  def change
    add_index :bills, :cached_schedule, using: :gin
  end
end
