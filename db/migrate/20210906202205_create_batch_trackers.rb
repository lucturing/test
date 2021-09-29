class CreateBatchTrackers < ActiveRecord::Migration[6.1]
  def change
    create_table :batch_trackers do |t|
      t.string :batch
      t.date :schedule_date, null: false
      t.datetime :started_at
      t.datetime :completed_at

      t.timestamps
    end

    add_index :batch_trackers, :schedule_date
  end
end
