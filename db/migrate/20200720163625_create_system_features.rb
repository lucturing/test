class CreateSystemFeatures < ActiveRecord::Migration[6.0]
  def change
    create_table :system_features do |t|
      t.string :feature
      t.string :value

      t.timestamps
    end
    add_index :system_features, :feature
  end
end
