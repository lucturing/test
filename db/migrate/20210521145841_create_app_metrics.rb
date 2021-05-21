class CreateAppMetrics < ActiveRecord::Migration[6.1]
  def change
    create_table :app_metrics do |t|
      t.string :range, null: false, default: 'day'
      t.datetime :starts_at, null: false
      t.datetime :ends_at, null: false
      t.jsonb :metrics, null: false, default: {}

      t.timestamps
    end

    add_index :app_metrics, %i[range starts_at ends_at]
  end
end
