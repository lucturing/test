class CreateCohorts < ActiveRecord::Migration[6.0]
  def change
    create_table :cohorts do |t|
      t.string :name, null: false
      t.text :features, array: true, null: false, default: []
      t.boolean :active, null: false, default: false

      t.timestamps
    end

    add_index :cohorts, :active
    add_index :cohorts, :name
  end
end
