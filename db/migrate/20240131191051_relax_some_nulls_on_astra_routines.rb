class RelaxSomeNullsOnAstraRoutines < ActiveRecord::Migration[7.0]
  def change
    change_column :astra_routines, :destination_user_id, :string, null: true
    change_column :astra_routines, :start_at, :datetime, null: true
    change_column :astra_routines, :astra_created_at, :datetime, null: true
  end
end
